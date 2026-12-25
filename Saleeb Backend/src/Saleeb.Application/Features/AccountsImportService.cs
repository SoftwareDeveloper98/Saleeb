using System.ComponentModel.DataAnnotations;
using System.Globalization;
using System.Text.Json;
using System.Text.RegularExpressions;
using Microsoft.EntityFrameworkCore;

namespace Saleeb.Application.Features;

public sealed partial class AccountsOperations
{
    private const int MaxImportRows = 1000;
    private static readonly Regex ImportPhone = new(@"^\+?[0-9]{8,15}$", RegexOptions.Compiled | RegexOptions.CultureInvariant);
    private static readonly HashSet<string> ExportableUserFields = new(StringComparer.Ordinal)
    {
        "id", "fullName", "role", "phone", "email", "accountId", "status", "family", "group", "joinedAt", "birthDate", "nationalId"
    };

    public async Task AuthorizeTemplateDownload(CancellationToken ct)
    {
        var scope = await _a.ScopeAsync(ct);
        if (scope.IsAdmin)
        {
            await _a.RequirePermissionAsync("accounts.download_template", null, ct);
            return;
        }
        var familyIds = new HashSet<Guid>(scope.FamilyIds);
        if (scope.GroupIds.Count > 0)
        {
            var groupFamilies = await _db.Groups.AsNoTracking().Where(g => scope.GroupIds.Contains(g.Id))
                .Select(g => g.FamilyId).Distinct().ToListAsync(ct);
            familyIds.UnionWith(groupFamilies);
        }
        foreach (var familyId in familyIds)
            if (await _a.CanPermitAsync("accounts.download_template", familyId, ct)) return;
        throw ApiException.Forbidden("You need user-management permission to download an import template.");
    }

    public async Task<UserImportPreviewDto> PreviewImport(List<UserImportRowInput> rows, CancellationToken ct)
    {
        var validated = await ValidateImportRows(rows, ct);
        return new UserImportPreviewDto(
            validated.Count,
            validated.Count(x => x.IsValid),
            validated.Count(x => !x.IsValid),
            validated);
    }

    public async Task<UserImportResultDto> ImportUsers(List<UserImportRowInput> rows, CancellationToken ct)
    {
        var preview = await ValidateImportRows(rows, ct);
        var byNumber = rows.ToDictionary(x => x.RowNumber);
        var failed = preview.Where(x => !x.IsValid)
            .Select(x => ImportError(byNumber[x.RowNumber], x.Errors)).ToList();
        var imported = 0;

        foreach (var row in preview.Where(x => x.IsValid))
        {
            ct.ThrowIfCancellationRequested();
            var input = byNumber[row.RowNumber];
            try
            {
                await Create(ToCreateRequest(input), ct);
                imported++;
            }
            catch (ApiException ex)
            {
                var errors = ex.Errors?.Values.SelectMany(x => x).Distinct().ToList() ?? new List<string>();
                if (errors.Count == 0) errors.Add(ex.Message);
                failed.Add(ImportError(input, errors));
            }
            catch (DbUpdateException)
            {
                // A concurrent registration may have claimed a unique phone/email since preview.
                // Detach the failed Added entities so later rows can still be committed safely.
                _db.ChangeTracker.Clear();
                failed.Add(ImportError(input, new List<string> { "A duplicate or conflicting record was created after validation. Review this row and retry." }));
            }
        }

        return new UserImportResultDto(imported, failed.Count, failed.OrderBy(x => x.RowNumber).ToList());
    }

    private async Task<List<UserImportPreviewRowDto>> ValidateImportRows(List<UserImportRowInput> rows, CancellationToken ct)
    {
        if (rows.Count is < 1 or > MaxImportRows)
            throw ApiException.Validation("file", $"An import must contain between 1 and {MaxImportRows} data rows.");
        if (rows.Any(x => x.RowNumber < 2) || rows.Select(x => x.RowNumber).Distinct().Count() != rows.Count)
            throw ApiException.Validation("file", "Import rows must have unique source row numbers starting at row 2.");

        var scope = await _a.ScopeAsync(ct);
        if (!scope.IsAdmin)
        {
            var familyIds = new HashSet<Guid>(scope.FamilyIds);
            if (scope.GroupIds.Count > 0)
            {
                var groupFamilies = await _db.Groups.AsNoTracking().Where(g => scope.GroupIds.Contains(g.Id))
                    .Select(g => g.FamilyId).Distinct().ToListAsync(ct);
                familyIds.UnionWith(groupFamilies);
            }
            var canImport = false;
            foreach (var familyId in familyIds)
                if (await _a.CanPermitAsync("accounts.import", familyId, ct)) { canImport = true; break; }
            if (!canImport) throw ApiException.Forbidden("You need user-management permission to import users.");
        }
        var normalizedPhones = rows.Select(x => Norm(x.Phone)).Where(x => x.Length > 0).Distinct().ToList();
        var normalizedEmails = rows.Select(x => Norm(x.Email)).Where(x => x.Length > 0).Distinct().ToList();
        var normalizedAccountIds = rows.Select(x => Norm(x.AccountId)).Where(x => x.Length > 0).Distinct().ToList();
        var knownPhones = normalizedPhones.Count == 0 ? new HashSet<string>() :
            (await _db.Users.AsNoTracking().Where(x => x.Phone != null && normalizedPhones.Contains(x.Phone.ToLower())).Select(x => x.Phone!).ToListAsync(ct))
            .Select(Norm).ToHashSet(StringComparer.Ordinal);
        var knownEmails = normalizedEmails.Count == 0 ? new HashSet<string>() :
            (await _db.Users.AsNoTracking().Where(x => x.Email != null && normalizedEmails.Contains(x.Email.ToLower())).Select(x => x.Email!).ToListAsync(ct))
            .Select(Norm).ToHashSet(StringComparer.Ordinal);
        var knownAccountIds = normalizedAccountIds.Count == 0 ? new HashSet<string>() :
            (await _db.Users.AsNoTracking().Where(x => x.Username != null && normalizedAccountIds.Contains(x.Username.ToLower())).Select(x => x.Username!).ToListAsync(ct))
            .Select(Norm).ToHashSet(StringComparer.Ordinal);

        var phoneRows = new Dictionary<string, int>(StringComparer.Ordinal);
        var emailRows = new Dictionary<string, int>(StringComparer.Ordinal);
        var accountIdRows = new Dictionary<string, int>(StringComparer.Ordinal);
        var result = new List<UserImportPreviewRowDto>(rows.Count);
        var now = DateTime.UtcNow.Date;

        foreach (var row in rows)
        {
            var errors = new List<string>();
            var name = row.FullName?.Trim() ?? "";
            var role = NormalizeRole(row.Role);
            var phone = Norm(row.Phone);
            var email = Norm(row.Email);
            var accountId = Norm(row.AccountId);

            if (role == null) errors.Add("Role must be student, servant, assistant_secretary, or secretary.");
            if (name.Length is < 3 or > 200) errors.Add("Full name is required and must be 3–200 characters.");
            if (!ImportPhone.IsMatch(row.Phone?.Trim() ?? "")) errors.Add("Phone must contain 8–15 digits, optionally starting with +.");
            if (string.IsNullOrWhiteSpace(row.Password)) errors.Add("Password is required for each imported account.");
            else
            {
                try { _pw.Validate(row.Password); }
                catch (ApiException ex) { errors.Add(ex.Message); }
            }
            if (email.Length > 0 && (!new EmailAddressAttribute().IsValid(email) || email.Length > 256)) errors.Add("Email is invalid or longer than 256 characters.");
            if (phone.Length > 0 && !phoneRows.TryAdd(phone, row.RowNumber)) errors.Add($"Phone duplicates row {phoneRows.GetValueOrDefault(phone)} in this file.");
            if (email.Length > 0 && !emailRows.TryAdd(email, row.RowNumber)) errors.Add($"Email duplicates row {emailRows.GetValueOrDefault(email)} in this file.");
            if (accountId.Length > 0 && !accountIdRows.TryAdd(accountId, row.RowNumber)) errors.Add($"Account ID duplicates row {accountIdRows.GetValueOrDefault(accountId)} in this file.");
            if (knownPhones.Contains(phone)) errors.Add("Phone is already registered.");
            if (email.Length > 0 && knownEmails.Contains(email)) errors.Add("Email is already registered.");
            if (accountId.Length > 0 && knownAccountIds.Contains(accountId)) errors.Add("Account ID is already registered.");
            if (accountId.Length > 64) errors.Add("Account ID cannot exceed 64 characters.");

            var familyId = Guid.TryParse(row.FamilyId, out var parsedFamily) ? parsedFamily : Guid.Empty;
            if (familyId == Guid.Empty) errors.Add("Family ID must be a valid family identifier.");
            var groupIds = ParseIds(row.GroupIds, "group IDs", errors);
            var stageIds = ParseIds(row.StageIds, "academic-year IDs", errors);

            var active = ParseOptionalBool(row.Active, true, "Active", errors);
            var deacon = ParseOptionalBool(row.IsDeacon, false, "IsDeacon", errors);
            var outside = ParseOptionalBool(row.OutsideArea, false, "OutsideArea", errors);
            _ = active; _ = deacon; _ = outside;
            if (!string.IsNullOrWhiteSpace(row.BirthDate))
            {
                if (!DateTime.TryParseExact(row.BirthDate.Trim(), ["yyyy-MM-dd", "yyyy/M/d", "M/d/yyyy"], CultureInfo.InvariantCulture, DateTimeStyles.None, out var birth) || birth.Date > now)
                    errors.Add("BirthDate must be a valid date in yyyy-MM-dd format and cannot be in the future.");
            }
            if (!string.IsNullOrWhiteSpace(row.WhatsAppPhone) && !ImportPhone.IsMatch(row.WhatsAppPhone.Trim())) errors.Add("WhatsAppPhone must contain 8–15 digits, optionally starting with +.");
            if ((row.GuardianName?.Length ?? 0) > 200) errors.Add("GuardianName cannot exceed 200 characters.");
            if (!string.IsNullOrWhiteSpace(row.GuardianPhone) && !ImportPhone.IsMatch(row.GuardianPhone.Trim())) errors.Add("GuardianPhone must contain 8–15 digits, optionally starting with +.");
            if (!string.IsNullOrWhiteSpace(row.FatherPhone) && !ImportPhone.IsMatch(row.FatherPhone.Trim())) errors.Add("FatherPhone must contain 8–15 digits, optionally starting with +.");
            if (!string.IsNullOrWhiteSpace(row.MotherPhone) && !ImportPhone.IsMatch(row.MotherPhone.Trim())) errors.Add("MotherPhone must contain 8–15 digits, optionally starting with +.");
            if (role == Roles.Student && string.IsNullOrWhiteSpace(row.FatherPhone) && string.IsNullOrWhiteSpace(row.MotherPhone))
                errors.Add("Please provide at least one parent/guardian mobile number.");
            if ((row.RegistrationNotes?.Length ?? 0) > 500) errors.Add("RegistrationNotes cannot exceed 500 characters.");

            if (role != null && familyId != Guid.Empty)
            {
                try
                {
                    await _a.EnsureFamilyAsync(familyId, ct);
                    await _a.RequirePermissionAsync("accounts.import", familyId, ct);
                    await _a.RequirePermissionAsync("accounts.create_" + (role == Roles.AssistantSecretary ? "assistant" : role), familyId, ct);
                    if (!scope.IsAdmin && Roles.Rank(role) >= Roles.Rank(scope.Role)) errors.Add("You may only import accounts below your own role.");
                    if (role == Roles.Secretary && !scope.IsAdmin) errors.Add("Only the system administrator may appoint a family secretary.");
                    if (role == Roles.Servant && !scope.IsAdmin && scope.Role != Roles.AssistantSecretary) errors.Add("Only an assistant secretary or system administrator may add servants.");
                }
                catch (ApiException ex) when (ex.Status is 403 or 404)
                {
                    errors.Add("You do not have permission to import this role into the selected family.");
                }
            }

            if (role == Roles.Student && groupIds.Count != 1) errors.Add("A student must be assigned to exactly one group.");
            if (role == Roles.Servant && groupIds.Count == 0) errors.Add("A servant must be assigned to at least one group.");
            if (role == Roles.Secretary && groupIds.Count > 0) errors.Add("A secretary cannot be assigned to a group.");

            if (familyId != Guid.Empty && groupIds.Count > 0)
            {
                var validIds = await _db.Groups.AsNoTracking()
                    .Where(g => groupIds.Contains(g.Id) && g.FamilyId == familyId && g.Status == "active")
                    .Select(g => g.Id).ToListAsync(ct);
                if (validIds.Count != groupIds.Distinct().Count()) errors.Add("One or more groups are inactive, unknown, or outside the selected family.");
                if (!scope.IsAdmin && scope.Role != Roles.Secretary && groupIds.Any(id => !scope.GroupIds.Contains(id)))
                    errors.Add("You may only assign users to groups you are responsible for.");
            }
            if (familyId != Guid.Empty && stageIds.Count > 0)
            {
                var validStages = await _db.Stages.AsNoTracking()
                    .Where(s => stageIds.Contains(s.Id) && s.FamilyId == familyId && s.Status == "active")
                    .Select(s => s.Id).ToListAsync(ct);
                if (validStages.Count != stageIds.Distinct().Count()) errors.Add("One or more academic years are inactive, unknown, or outside the selected family.");
            }
            if (role == Roles.AssistantSecretary && groupIds.Count == 0 && stageIds.Count == 0) errors.Add("An assistant secretary must be assigned to at least one group or academic year.");
            if (role != Roles.AssistantSecretary && stageIds.Count > 0) errors.Add("Academic-year assignments are only valid for assistant secretaries.");

            result.Add(new UserImportPreviewRowDto(row.RowNumber, name, role ?? row.Role?.Trim() ?? "", row.Phone?.Trim() ?? "", errors.Count == 0, errors.Distinct().ToList()));
        }
        return result;
    }

    private static CreateAccountRequest ToCreateRequest(UserImportRowInput row)
    {
        var role = NormalizeRole(row.Role) ?? throw ApiException.Validation("role", "Unknown role.");
        var familyId = Guid.Parse(row.FamilyId!);
        var groupIds = ParseIds(row.GroupIds, "group IDs", new List<string>());
        var stageIds = ParseIds(row.StageIds, "academic-year IDs", new List<string>());
        DateTime? birth = string.IsNullOrWhiteSpace(row.BirthDate) ? null : DateTime.Parse(row.BirthDate, CultureInfo.InvariantCulture, DateTimeStyles.AssumeUniversal).ToUniversalTime();
        return new CreateAccountRequest(
            role, row.FullName!.Trim(), row.Phone!.Trim(), NullIfBlank(row.Email), NullIfBlank(row.AccountId), row.Password,
            familyId, groupIds.Count == 0 ? null : groupIds[0],
            groupIds, ParseOptionalBool(row.Active, true, "Active", new List<string>()),
            NullIfBlank(row.GuardianName), NullIfBlank(row.GuardianPhone),
            BirthDate: birth,
            WhatsAppPhone: NullIfBlank(row.WhatsAppPhone),
            IsDeacon: ParseOptionalBool(row.IsDeacon, false, "IsDeacon", new List<string>()),
            OutsideArea: ParseOptionalBool(row.OutsideArea, false, "OutsideArea", new List<string>()),
            RegistrationNotes: NullIfBlank(row.RegistrationNotes),
            ServiceClass: NullIfBlank(row.ServiceClass),
            ServiceClassYear: NullIfBlank(row.ServiceClassYear),
            StageIds: stageIds,
            FatherPhone: NullIfBlank(row.FatherPhone),
            MotherPhone: NullIfBlank(row.MotherPhone));
    }

    private static List<Guid> ParseIds(string? raw, string label, List<string> errors)
    {
        if (string.IsNullOrWhiteSpace(raw)) return new List<Guid>();
        var ids = new List<Guid>();
        foreach (var token in raw.Split(';', StringSplitOptions.TrimEntries | StringSplitOptions.RemoveEmptyEntries))
        {
            if (Guid.TryParse(token, out var id) && id != Guid.Empty) ids.Add(id);
            else errors.Add($"{label} must be semicolon-separated valid IDs.");
        }
        if (ids.Count != ids.Distinct().Count()) errors.Add($"{label} contain duplicates.");
        return ids.Distinct().ToList();
    }

    private static bool ParseOptionalBool(string? raw, bool fallback, string field, List<string> errors)
    {
        if (string.IsNullOrWhiteSpace(raw)) return fallback;
        if (bool.TryParse(raw.Trim(), out var value)) return value;
        if (raw.Trim() == "1") return true;
        if (raw.Trim() == "0") return false;
        errors.Add($"{field} must be true or false.");
        return fallback;
    }

    private static string? NormalizeRole(string? raw) => raw?.Trim().ToLowerInvariant() switch
    {
        "student" => Roles.Student,
        "servant" => Roles.Servant,
        "assistant_secretary" or "assistant secretary" => Roles.AssistantSecretary,
        "secretary" => Roles.Secretary,
        _ => null
    };

    private static string Norm(string? value) => value?.Trim().ToLowerInvariant() ?? "";
    private static string? NullIfBlank(string? value) => string.IsNullOrWhiteSpace(value) ? null : value.Trim();
    private static UserImportErrorDto ImportError(UserImportRowInput row, List<string> errors) => new(row.RowNumber, row.FullName?.Trim() ?? "", NormalizeRole(row.Role) ?? row.Role?.Trim() ?? "", row.Phone?.Trim() ?? "", NullIfBlank(row.Email), errors);

    public async Task<List<UserDataExportRow>> ExportRealData(UserDataExportRequest request, CancellationToken ct)
    {
        var scope = await _a.ScopeAsync(ct);
        if (!scope.IsAdmin) throw ApiException.Forbidden("Only the system administrator may export real user data.");
        await _a.RequirePermissionAsync("accounts.export_real_data", null, ct);
        var fields = request.Fields.Select(x => x.Trim()).Distinct(StringComparer.Ordinal).ToList();
        if (fields.Count == 0 || fields.Any(x => !ExportableUserFields.Contains(x)))
            throw ApiException.Validation("fields", "Choose one or more supported export fields.");
        if (request.Format is not ("csv" or "xlsx")) throw ApiException.Validation("format", "Format must be csv or xlsx.");
        if (request.Role != null && !Roles.All.Contains(request.Role)) throw ApiException.Validation("role", "Unknown role.");
        if (request.Status != null && request.Status is not ("active" or "inactive" or "pending" or "rejected" or "suspended")) throw ApiException.Validation("status", "Unknown status.");

        IQueryable<User> query = _db.Users.AsNoTracking();
        if (request.FamilyId.HasValue) query = query.Where(u => _db.FamilyMembers.Any(m => m.UserId == u.Id && m.FamilyId == request.FamilyId.Value));
        if (request.GroupId.HasValue) query = query.Where(u => _db.GroupAssignments.Any(a => a.UserId == u.Id && a.GroupId == request.GroupId.Value && (a.To == null || a.To > DateTime.UtcNow)));
        if (request.StageId.HasValue) query = query.Where(u => _db.GroupAssignments.Any(a => a.UserId == u.Id && (a.To == null || a.To > DateTime.UtcNow) && _db.Groups.Any(g => g.Id == a.GroupId && g.StageId == request.StageId.Value)));
        if (request.Role != null) query = query.Where(u => u.Role == request.Role);
        if (request.Status != null) query = query.Where(u => u.Status == request.Status);

        const int maxExport = 50000;
        var users = await query.OrderBy(u => u.Id).Take(maxExport + 1)
            .Select(u => new { u.Id, u.FullName, u.Role, u.Phone, u.Email, u.Username, u.LegacyCode, u.Status, u.JoinedAt, u.BirthDate, u.NationalId })
            .ToListAsync(ct);
        if (users.Count > maxExport) throw ApiException.Validation("filters", $"The export exceeds {maxExport} records. Narrow your filters and retry.");
        var userIds = users.Select(x => x.Id).ToList();
        var families = await _db.FamilyMembers.AsNoTracking().Where(m => userIds.Contains(m.UserId))
            .Join(_db.Families.AsNoTracking(), m => m.FamilyId, f => f.Id, (m, f) => new { m.UserId, f.Name })
            .ToListAsync(ct);
        var groups = await _db.GroupAssignments.AsNoTracking().Where(a => userIds.Contains(a.UserId) && (a.To == null || a.To > DateTime.UtcNow))
            .Join(_db.Groups.AsNoTracking(), a => a.GroupId, g => g.Id, (a, g) => new { a.UserId, g.Name })
            .ToListAsync(ct);
        var familyNames = families.GroupBy(x => x.UserId).ToDictionary(x => x.Key, x => string.Join("; ", x.Select(v => v.Name).Distinct()));
        var groupNames = groups.GroupBy(x => x.UserId).ToDictionary(x => x.Key, x => string.Join("; ", x.Select(v => v.Name).Distinct()));
        var output = users.Select(u =>
        {
            var map = new Dictionary<string, string?>(StringComparer.Ordinal);
            foreach (var field in fields)
                map[field] = field switch
                {
                    "id" => u.Id.ToString(),
                    "fullName" => u.FullName,
                    "role" => u.Role,
                    "phone" => u.Phone,
                    "email" => u.Email,
                    "accountId" => u.Username ?? u.LegacyCode,
                    "status" => u.Status,
                    "family" => familyNames.GetValueOrDefault(u.Id, ""),
                    "group" => groupNames.GetValueOrDefault(u.Id, ""),
                    "joinedAt" => u.JoinedAt.ToString("O", CultureInfo.InvariantCulture),
                    "birthDate" => u.BirthDate?.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture),
                    "nationalId" => u.NationalId,
                    _ => null
                };
            return new UserDataExportRow(map);
        }).ToList();

        var audit = new
        {
            fields,
            filters = new { request.FamilyId, request.StageId, request.GroupId, request.Role, request.Status },
            recordCount = output.Count,
            format = request.Format,
            timestampUtc = DateTime.UtcNow
        };
        _db.AuditLogs.Add(new AuditLog
        {
            ActorId = scope.UserId,
            Action = "account.export_real_data",
            Entity = "User",
            Detail = JsonSerializer.Serialize(audit)
        });
        await _db.SaveChangesAsync(ct);
        return output;
    }
}
