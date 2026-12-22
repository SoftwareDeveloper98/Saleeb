using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;
using System.Security.Cryptography;

namespace Saleeb.Application.Features;

public interface IAccountsService
{
    Task<PagedResult<AccountRowDto>> List(PageQuery p, string? role, Guid? familyId, Guid? groupId, bool? active, CancellationToken ct);
    Task<AccountDetailDto> Get(Guid id, CancellationToken ct);
    Task<ApiResult> Create(CreateAccountRequest r, CancellationToken ct);
    Task<AccountDetailDto> Update(Guid id, UpdateAccountRequest r, CancellationToken ct);
    Task<ApiResult> SetStatus(Guid id, StatusRequest r, CancellationToken ct);
    Task<TempPasswordDto> ResetPassword(Guid id, CancellationToken ct);
    Task<ApiResult> SetPassword(Guid id, SetPasswordRequest r, CancellationToken ct);
    Task<ApiResult> Delete(Guid id, CancellationToken ct);
    Task<ApiResult> Reassign(ReassignRequest r, CancellationToken ct);
    Task<ApiResult> AuthorizeCopy(CopyLogRequest r, CancellationToken ct);
    Task<List<AccountHistoryDto>> History(CancellationToken ct);
}

public sealed class AccountsService : ServiceBase, IAccountsService
{
    private readonly IAppDbContext _db;
 private readonly IAccessService _a;
 private readonly IPasswordService _pw;
 private readonly IAuthStateCache _auth;
 private readonly PermissionWorkspaceStore _store;

    public AccountsService(IAppDbContext db, IAccessService a, IPasswordService pw, IAuthStateCache auth, PermissionWorkspaceStore store) { _db = db; _a = a; _pw = pw; _auth = auth; _store = store; }


    private static readonly Dictionary<string, System.Linq.Expressions.Expression<Func<User, object?>>> Sort = new() { ["fullName"] = u => u.FullName, ["createdAt"] = u => u.CreatedAt, ["role"] = u => u.Role, ["joinedAt"] = u => u.JoinedAt };

    public async Task<PagedResult<AccountRowDto>> List(PageQuery p, string? role, Guid? familyId, Guid? groupId, bool? active, CancellationToken ct)
    {
        await _a.RequirePermissionAsync("accounts.view", familyId, ct);
        var q = await VisibleUsersAsync(familyId, ct);
        if (!string.IsNullOrWhiteSpace(role)) q = q.Where(u => u.Role == role);
        if (active.HasValue) q = q.Where(u => (u.Status == "active") == active.Value);
        if (groupId.HasValue) { var now = DateTime.UtcNow; q = q.Where(u => _db.GroupAssignments.Any(a => a.UserId == u.Id && a.GroupId == groupId && (a.To == null || a.To > now))); }
        if (!string.IsNullOrWhiteSpace(p.Q)) { var l = Text.Like(p.Q!); q = q.Where(u => EF.Functions.Like(u.FullName, l, "\\") || (u.Phone != null && EF.Functions.Like(u.Phone, l, "\\")) || (u.Email != null && EF.Functions.Like(u.Email, l, "\\")) || (u.Username != null && EF.Functions.Like(u.Username, l, "\\"))); }
        q = q.OrderByKey(p, Sort, "fullName");
        var now2 = DateTime.UtcNow;
        var res = await q.ToPagedAsync(p, u => new AccountRowDto(u.Id, u.Username ?? u.LegacyCode, u.FullName, u.Role, u.Status == "active", u.Email, u.Phone,
            _db.FamilyMembers.Where(m => m.UserId == u.Id).Select(m => (Guid?)m.FamilyId).FirstOrDefault(),
            _db.FamilyMembers.Where(m => m.UserId == u.Id).Join(_db.Families, m => m.FamilyId, f => f.Id, (m, f) => f.Name).FirstOrDefault() ?? "",
            _db.GroupAssignments.Where(a => a.UserId == u.Id && (a.To == null || a.To > now2)).Join(_db.Groups, a => a.GroupId, g => g.Id, (a, g) => g.Name).ToList(),
            u.MustChangePassword, u.JoinedAt), ct);
        var custom = await _store.GetCustomRolesAsync(ct);
        return new PagedResult<AccountRowDto>
        {
            Items = res.Items.Select(r => r with { CustomRoleId = custom.Assignments.GetValueOrDefault(r.Id.ToString()) }).ToList(),
            Page = res.Page, PageSize = res.PageSize, TotalCount = res.TotalCount, TotalPages = res.TotalPages, HasNext = res.HasNext, HasPrevious = res.HasPrevious,
        };
    }

    public async Task<AccountDetailDto> Get(Guid id, CancellationToken ct)
    {
        var self = id == _a.UserId;
        if (!self) await _a.RequirePermissionAsync("accounts.view", null, ct);
        var u = await (await VisibleUsersAsync(null, ct, includeSelf: true)).FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw ApiException.NotFound("Account");
        var famId = await _db.FamilyMembers.Where(m => m.UserId == id).Select(m => (Guid?)m.FamilyId).FirstOrDefaultAsync(ct);
        var showNid = self || await _a.CanPermitAsync("accounts.view_national_id", famId, ct);
        var now = DateTime.UtcNow;
        var groups = await _db.GroupAssignments.Where(a => a.UserId == id && (a.To == null || a.To > now)).Join(_db.Groups, a => a.GroupId, g => g.Id, (a, g) => new { g.Id, g.Name }).ToListAsync(ct);
        var famName = famId.HasValue ? await _db.Families.Where(f => f.Id == famId).Select(f => f.Name).FirstOrDefaultAsync(ct) ?? "" : "";
        var custom = await _store.GetCustomRolesAsync(ct);
        var row = new AccountRowDto(u.Id, u.Username ?? u.LegacyCode, u.FullName, u.Role, u.Status == "active", u.Email, u.Phone, famId, famName, groups.Select(g => g.Name).ToList(), u.MustChangePassword, u.JoinedAt, custom.Assignments.GetValueOrDefault(id.ToString()));
        return new AccountDetailDto(row, u.DisplayName, u.Avatar, u.BirthDate, showNid ? u.NationalId : null, groups.Select(g => g.Id).ToList(), u.GuardianName, u.GuardianPhone, u.ConfessionFather, u.ConfessionChurch, u.IsDeacon, u.Bio, u.FatherPhone, u.MotherPhone, row.CustomRoleId, u.BioEn, u.ConfessionFatherEn, u.ConfessionChurchEn, u.WhatsAppPhone, u.OutsideArea, u.RegistrationNotes ?? u.Bio, new AccountAddressDto(u.AddressBuilding, u.AddressStreet, u.AddressBranchesFrom, u.AddressLandmark, u.AddressFloor, u.AddressApartment), u.ServiceClass, u.ServiceClassYear);
    }

    public async Task<ApiResult> Create(CreateAccountRequest r, CancellationToken ct)
    {
        if (r.Role is not (Roles.Secretary or Roles.AssistantSecretary or Roles.Servant or Roles.Student)) throw ApiException.Validation("role", "Role must be secretary, assistant_secretary, servant or student.");
        await _a.EnsureFamilyAsync(r.FamilyId, ct);
        await _a.RequirePermissionAsync("accounts.create_" + (r.Role == Roles.AssistantSecretary ? "assistant" : r.Role), r.FamilyId, ct);
        if (_a.Role != Roles.Admin && Roles.Rank(_a.Role) <= Roles.Rank(r.Role)) throw ApiException.Forbidden("You can only create accounts below your own role.");
        var phone = r.Phone.Trim();
        if (await _db.Users.AnyAsync(u => u.Phone == phone, ct)) throw ApiException.Conflict("This phone number is already registered.", "duplicate_phone");
        if (!string.IsNullOrWhiteSpace(r.Email) && await _db.Users.AnyAsync(u => u.Email == r.Email, ct)) throw ApiException.Conflict("This email is already registered.", "duplicate_email");
        if (!string.IsNullOrWhiteSpace(r.AccountId) && await _db.Users.AnyAsync(u => u.Username == r.AccountId, ct)) throw ApiException.Conflict("This account id is already used.", "duplicate_account_id");
        if (Roles.IsStaff(r.Role))
        {
            if (!NationalIdRules.IsValid(r.NationalId)) throw ApiException.Validation("nationalId", "National ID must be 14 digits.");
            if (r.BirthDate is null || r.BirthDate.Value.Date > DateTime.UtcNow.Date) throw ApiException.Validation("birthDate", "Enter a valid date of birth.");
            if (string.IsNullOrWhiteSpace(r.ConfessionFather)) throw ApiException.Validation("confessionFather", "Confession father is required.");
            if (string.IsNullOrWhiteSpace(r.ConfessionChurch)) throw ApiException.Validation("confessionChurch", "Confession church is required.");
            if (r.IsDeacon is null) throw ApiException.Validation("isDeacon", "Choose whether the account holder is a deacon.");
            if (r.OutsideArea is null) throw ApiException.Validation("outsideArea", "Choose whether the account holder is outside the area.");
            EnsureRequired(r.ServiceClass, "serviceClass", 160);
            EnsureRequired(r.ServiceClassYear, "serviceClassYear", 80);
            if (r.Address is null) throw ApiException.Validation("address", "Complete every address field.");
            EnsureRequired(r.Address.Building, "address.building", 80);
            EnsureRequired(r.Address.Street, "address.street", 160);
            EnsureRequired(r.Address.BranchesFrom, "address.branchesFrom", 250);
            EnsureRequired(r.Address.Landmark, "address.landmark", 250);
            EnsureRequired(r.Address.Floor, "address.floor", 40);
            EnsureRequired(r.Address.Apartment, "address.apartment", 40);
        }
        var nationalId = await NationalIdRules.ResolveNewAsync(_db, r.NationalId, ct);
        var groupIds = (r.GroupIds ?? new()).Concat(r.GroupId.HasValue ? new[] { r.GroupId.Value } : Array.Empty<Guid>()).Distinct().ToList();
        if (r.Role == Roles.Student && groupIds.Count > 1) throw ApiException.Validation("groupIds", "A student belongs to exactly one group.");
        if (groupIds.Count > 0)
        {
            var valid = await _db.Groups.CountAsync(g => groupIds.Contains(g.Id) && g.FamilyId == r.FamilyId, ct);
            if (valid != groupIds.Count) throw ApiException.Validation("groupIds", "A group does not belong to this family.");
            var s = await _a.ScopeAsync(ct);
            if (!s.IsAdmin && s.Role != Roles.Secretary && groupIds.Any(g => !s.GroupIds.Contains(g))) throw ApiException.Forbidden("You can only add people to your own groups.");
        }
        string? generated = null; var pass = r.Password;
        if (string.IsNullOrWhiteSpace(pass)) { pass = Generate(); generated = pass; } else _pw.Validate(pass);
        var customRoleId = await PrepareCustomRoleAsync(r.CustomRoleId, r.Role, ct);
        var u = new User
        {
            GuardianName = r.Role == Roles.Student ? Clean(r.GuardianName) : null, GuardianPhone = r.Role == Roles.Student ? Clean(r.GuardianPhone) : null,
            ConfessionFather = Clean(r.ConfessionFather), ConfessionFatherEn = Clean(r.ConfessionFatherEn), ConfessionChurch = Clean(r.ConfessionChurch), ConfessionChurchEn = Clean(r.ConfessionChurchEn), IsDeacon = r.IsDeacon ?? false, OutsideArea = r.OutsideArea ?? false, Bio = Clean(r.Bio), BioEn = Clean(r.BioEn),
            FatherPhone = r.Role == Roles.Student ? Clean(r.FatherPhone) : null, MotherPhone = r.Role == Roles.Student ? Clean(r.MotherPhone) : null,
            BirthDate = r.BirthDate,
            WhatsAppPhone = Clean(r.WhatsAppPhone), RegistrationNotes = Clean(r.RegistrationNotes),
            ServiceClass = Roles.IsStaff(r.Role) ? Clean(r.ServiceClass) : null,
            ServiceClassYear = Roles.IsStaff(r.Role) ? Clean(r.ServiceClassYear) : null,
            AddressBuilding = Clean(r.Address?.Building), AddressStreet = Clean(r.Address?.Street),
            AddressBranchesFrom = Clean(r.Address?.BranchesFrom), AddressLandmark = Clean(r.Address?.Landmark),
            AddressFloor = Clean(r.Address?.Floor), AddressApartment = Clean(r.Address?.Apartment),
            Role = r.Role, FullName = r.FullName.Trim(), DisplayName = r.FullName.Trim(), Phone = phone, NationalId = nationalId, Email = string.IsNullOrWhiteSpace(r.Email) ? null : r.Email.Trim(), Username = string.IsNullOrWhiteSpace(r.AccountId) ? null : r.AccountId.Trim(), PasswordHash = _pw.Hash(pass), MustChangePassword = true, Status = r.Active ? "active" : "inactive", CreatedBy = _a.UserId,
        };
        _db.Users.Add(u);
        _db.FamilyMembers.Add(new FamilyMember { FamilyId = r.FamilyId, UserId = u.Id, RoleInFamily = r.Role });
        var ar = r.Role == Roles.Student ? "student" : r.Role == Roles.Servant ? "servant" : "assistant_secretary";
        foreach (var g in groupIds) _db.GroupAssignments.Add(new GroupAssignment { GroupId = g, UserId = u.Id, AssignmentRole = ar });
        _db.AuditLogs.Add(new AuditLog { ActorId = _a.UserId, Action = "account.create", Entity = "User", EntityId = u.Id.ToString(), Detail = r.Role });
        await _db.SaveChangesAsync(ct);
        if (!string.IsNullOrEmpty(customRoleId)) await ApplyCustomRoleAsync(u.Id, customRoleId, ct);
        return Created($"api/v1/accounts/{u.Id}", new CreatedAccountDto(u.Id, u.Username ?? u.Phone!, u.FullName, u.Role, nationalId, generated));
    }

    public async Task<AccountDetailDto> Update(Guid id, UpdateAccountRequest r, CancellationToken ct)
    {
        var u = await LoadManageableAsync(id, "accounts.edit", ct, allowSelfForStaff: true);
        var famId = await _db.FamilyMembers.Where(m => m.UserId == id).Select(m => (Guid?)m.FamilyId).FirstOrDefaultAsync(ct);
        if (r.Phone != null && r.Phone != u.Phone && await _db.Users.AnyAsync(x => x.Phone == r.Phone && x.Id != id, ct)) throw ApiException.Conflict("This phone number is already registered.", "duplicate_phone");
        if (r.Email != null && r.Email != u.Email && await _db.Users.AnyAsync(x => x.Email == r.Email && x.Id != id, ct)) throw ApiException.Conflict("This email is already registered.", "duplicate_email");
        var nid = r.NationalId?.Trim();
        if (!string.IsNullOrEmpty(nid) && nid != u.NationalId) await _a.RequirePermissionAsync("accounts.edit_sensitive", famId, ct);
        var customRoleChange = r.CustomRoleId == null ? null : await PrepareCustomRoleAsync(r.CustomRoleId, u.Role, ct);
        u.FullName = r.FullName.Trim(); u.DisplayName = string.IsNullOrWhiteSpace(r.DisplayName) ? u.FullName : r.DisplayName.Trim();
        u.Phone = r.Phone ?? u.Phone; u.Email = string.IsNullOrWhiteSpace(r.Email) ? null : r.Email; u.Avatar = r.Avatar; u.BirthDate = r.BirthDate; u.UpdatedBy = _a.UserId;
        if (!string.IsNullOrEmpty(nid) && nid != u.NationalId)
        {
            if (!NationalIdRules.IsValid(nid)) throw ApiException.Validation("nationalId", "National ID must be 14 digits.");
            if (await _db.Users.AnyAsync(x => x.NationalId == nid && x.Id != id, ct)) throw ApiException.Conflict("This National ID is already registered.", "duplicate_national_id");
            u.NationalId = nid;
        }
        if (r.ConfessionFather != null) u.ConfessionFather = Clean(r.ConfessionFather); if (r.ConfessionFatherEn != null) u.ConfessionFatherEn = Clean(r.ConfessionFatherEn);
        if (r.ConfessionChurch != null) u.ConfessionChurch = Clean(r.ConfessionChurch); if (r.ConfessionChurchEn != null) u.ConfessionChurchEn = Clean(r.ConfessionChurchEn);
        if (r.Bio != null) u.Bio = Clean(r.Bio); if (r.BioEn != null) u.BioEn = Clean(r.BioEn); if (r.IsDeacon != null) u.IsDeacon = r.IsDeacon.Value;
        if (r.OutsideArea != null) u.OutsideArea = r.OutsideArea.Value;
        if (r.WhatsAppPhone != null) u.WhatsAppPhone = Clean(r.WhatsAppPhone);
        if (r.RegistrationNotes != null) u.RegistrationNotes = Clean(r.RegistrationNotes);
        if (Roles.IsStaff(u.Role))
        {
            if (r.ServiceClass != null) u.ServiceClass = Clean(r.ServiceClass);
            if (r.ServiceClassYear != null) u.ServiceClassYear = Clean(r.ServiceClassYear);
        }
        if (r.Address != null)
        {
            u.AddressBuilding = Clean(r.Address.Building); u.AddressStreet = Clean(r.Address.Street);
            u.AddressBranchesFrom = Clean(r.Address.BranchesFrom); u.AddressLandmark = Clean(r.Address.Landmark);
            u.AddressFloor = Clean(r.Address.Floor); u.AddressApartment = Clean(r.Address.Apartment);
        }
        if (u.Role == Roles.Student) { if (r.FatherPhone != null) u.FatherPhone = Clean(r.FatherPhone); if (r.MotherPhone != null) u.MotherPhone = Clean(r.MotherPhone); }
        if (u.Role == Roles.Student) { if (r.GuardianName != null) u.GuardianName = Clean(r.GuardianName); if (r.GuardianPhone != null) u.GuardianPhone = Clean(r.GuardianPhone); } // null = unchanged, "" = clear
        _db.AuditLogs.Add(new AuditLog { ActorId = _a.UserId, Action = "account.update", Entity = "User", EntityId = id.ToString() });
        await _db.SaveChangesAsync(ct);
        if (customRoleChange != null)
        {
            await ApplyCustomRoleAsync(id, customRoleChange, ct);
            _db.AuditLogs.Add(new AuditLog { ActorId = _a.UserId, Action = "account.custom_role", Entity = "User", EntityId = id.ToString(), Detail = customRoleChange });
            await _db.SaveChangesAsync(ct);
        }
        return await Get(id, ct);
    }

    /// <summary>
    /// Validates a requested custom-role assignment (Admin only, staff accounts only, role must exist).
    /// Returns null for "unchanged", "" for "return to built-in role", or the role id to assign.
    /// </summary>
    private async Task<string?> PrepareCustomRoleAsync(string? requested, string role, CancellationToken ct)
    {
        if (requested == null) return null;
        if (!Roles.IsStaff(role)) throw ApiException.Validation("customRoleId", "Custom roles can only be assigned to staff accounts.");
        if (_a.Role != Roles.Admin) throw ApiException.Forbidden("Only the Admin can assign custom roles.");
        var rid = requested.Trim();
        if (rid.Length == 0) return "";
        var set = await _store.GetCustomRolesAsync(ct);
        if (!set.Roles.Any(x => x.Id == rid)) throw ApiException.Validation("customRoleId", $"Unknown custom role '{rid}'.");
        return rid;
    }

    private async Task ApplyCustomRoleAsync(Guid userId, string rid, CancellationToken ct)
    {
        var set = await _store.GetCustomRolesAsync(ct);
        if (rid.Length == 0) set.Assignments.Remove(userId.ToString());
        else set.Assignments[userId.ToString()] = rid;
        await _store.SaveCustomRolesAsync(set, ct);
    }

    public async Task<ApiResult> SetStatus(Guid id, StatusRequest r, CancellationToken ct)
    {
        if (id == _a.UserId) throw ApiException.Validation("active", "You cannot change your own status.");
        var u = await LoadManageableAsync(id, "accounts.set_status", ct);
        u.Status = r.Active ? "active" : "inactive";
        if (!r.Active) { u.CredentialVersion++; await _db.RefreshTokens.Where(t => t.UserId == id && t.RevokedAt == null).ExecuteUpdateAsync(s => s.SetProperty(t => t.RevokedAt, DateTime.UtcNow), ct); }
        _db.AuditLogs.Add(new AuditLog { ActorId = _a.UserId, Action = r.Active ? "account.activate" : "account.deactivate", Entity = "User", EntityId = id.ToString() });
        await _db.SaveChangesAsync(ct); _auth.Invalidate(id);
        return NoContent();
    }

    public async Task<TempPasswordDto> ResetPassword(Guid id, CancellationToken ct)
    {
        if (id == _a.UserId) throw ApiException.Validation("id", "Use change-password for your own account.");
        var u = await LoadManageableAsync(id, "password_resets.generate_temporary", ct);
        var temp = Generate();
        u.PasswordHash = _pw.Hash(temp); u.MustChangePassword = true; u.CredentialVersion++;
        await _db.RefreshTokens.Where(t => t.UserId == id && t.RevokedAt == null).ExecuteUpdateAsync(s => s.SetProperty(t => t.RevokedAt, DateTime.UtcNow), ct);
        _db.AuditLogs.Add(new AuditLog { ActorId = _a.UserId, Action = "account.reset_password", Entity = "User", EntityId = id.ToString() });
        await _db.SaveChangesAsync(ct); _auth.Invalidate(id);
        return new TempPasswordDto(temp);
    }


    /// <summary>An admin or the people above the account choose its new password (password_resets.set_password); the account must change it at next login and is signed out everywhere.</summary>
    public async Task<ApiResult> SetPassword(Guid id, SetPasswordRequest r, CancellationToken ct)
    {
        if (id == _a.UserId) throw ApiException.Validation("id", "Use change-password for your own account.");
        var u = await LoadManageableAsync(id, "password_resets.set_password", ct);
        _pw.Validate(r.Password);
        u.PasswordHash = _pw.Hash(r.Password); u.MustChangePassword = true; u.CredentialVersion++;
        await _db.RefreshTokens.Where(t => t.UserId == id && t.RevokedAt == null).ExecuteUpdateAsync(s => s.SetProperty(t => t.RevokedAt, DateTime.UtcNow), ct);
        _db.AuditLogs.Add(new AuditLog { ActorId = _a.UserId, Action = "account.set_password", Entity = "User", EntityId = id.ToString() });
        await _db.SaveChangesAsync(ct); _auth.Invalidate(id); return NoContent();
    }

    /// <summary>Deletes an account (soft: it stops working at once, its history stays). Admin only; nobody deletes themselves or another admin.</summary>
    public async Task<ApiResult> Delete(Guid id, CancellationToken ct)
    {
        var s = await _a.ScopeAsync(ct); if (!s.IsAdmin) throw ApiException.Forbidden("Only an administrator deletes accounts.");
        if (id == s.UserId) throw ApiException.Validation("id", "You cannot delete your own account.");
        var u = await _db.Users.FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw ApiException.NotFound("Account");
        if (u.Role == Roles.Admin) throw ApiException.Forbidden("An administrator account cannot be deleted here.");
        u.IsDeleted = true; u.Status = "inactive"; u.CredentialVersion++;
        await _db.RefreshTokens.Where(t => t.UserId == id && t.RevokedAt == null).ExecuteUpdateAsync(x => x.SetProperty(t => t.RevokedAt, DateTime.UtcNow), ct);
        _db.AuditLogs.Add(new AuditLog { ActorId = s.UserId, Action = "account.delete", Entity = "User", EntityId = id.ToString(), Detail = u.Role });
        await _db.SaveChangesAsync(ct); _auth.Invalidate(id); return NoContent();
    }

    /// <summary>Moves students to another group of the same family (accounts.bulk_assign). All or nothing: every student must be in the caller's scope.</summary>
    public async Task<ApiResult> Reassign(ReassignRequest r, CancellationToken ct)
    {
        var g = await _db.Groups.FirstOrDefaultAsync(x => x.Id == r.GroupId, ct) ?? throw ApiException.NotFound("Group");
        await _a.EnsureFamilyAsync(g.FamilyId, ct); await _a.RequirePermissionAsync("accounts.bulk_assign", g.FamilyId, ct);
        var s = await _a.ScopeAsync(ct);
        if (!s.IsAdmin && s.Role != Roles.Secretary && !s.GroupIds.Contains(g.Id)) throw ApiException.Forbidden("You can only move students into your own groups.");
        var ids = r.StudentIds.Distinct().ToList(); var now = DateTime.UtcNow;
        foreach (var sid in ids) await _a.EnsureStudentAsync(sid, g.FamilyId, ct); // students of THIS family and in the caller's scope
        var open = await _db.GroupAssignments.Where(a => ids.Contains(a.UserId) && a.AssignmentRole == "student" && (a.To == null || a.To > now)).ToListAsync(ct);
        foreach (var a in open) { if (a.GroupId == g.Id) continue; a.To = now; }
        foreach (var sid in ids.Where(i => !open.Any(a => a.UserId == i && a.GroupId == g.Id))) _db.GroupAssignments.Add(new GroupAssignment { GroupId = g.Id, UserId = sid, AssignmentRole = "student", From = now, CreatedBy = _a.UserId });
        foreach (var sid in ids) _db.AuditLogs.Add(new AuditLog { ActorId = _a.UserId, Action = "account.reassign", Entity = "User", EntityId = sid.ToString(), Detail = g.Name });
        await _db.SaveChangesAsync(ct); return NoContent();
    }

    /// <summary>Asked BEFORE the app builds a copy/export of people's data: checks accounts.copy (one) or accounts.bulk_copy (many) for every account, and records that a copy happened (counts and a flag, never the data).</summary>
    public async Task<ApiResult> AuthorizeCopy(CopyLogRequest r, CancellationToken ct)
    {
        var ids = r.Ids.Distinct().ToList(); var s = await _a.ScopeAsync(ct);
        if (!(ids.Count == 1 && ids[0] == s.UserId))
            foreach (var id in ids)
            {
                var u = await (await VisibleUsersAsync(null, ct, includeSelf: true)).FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw ApiException.NotFound("Account");
                var fam = await _db.FamilyMembers.Where(m => m.UserId == id).Select(m => (Guid?)m.FamilyId).FirstOrDefaultAsync(ct);
                await _a.RequirePermissionAsync(ids.Count > 1 ? "accounts.bulk_copy" : "accounts.copy", fam, ct);
                if (r.Sensitive) await _a.RequirePermissionAsync("accounts.export_sensitive", fam, ct);
            }
        _db.AuditLogs.Add(new AuditLog { ActorId = s.UserId, Action = ids.Count > 1 ? "account.bulk_copy" : "account.copy", Entity = "User", EntityId = ids[0].ToString(), Detail = $"count={ids.Count},{r.Format}{(r.Sensitive ? ",sensitive" : "")}" });
        await _db.SaveChangesAsync(ct); return NoContent();
    }

    /// <summary>Recent account actions about accounts the caller may see (accounts.view_history), newest first.</summary>
    public async Task<List<AccountHistoryDto>> History(CancellationToken ct)
    {
        await _a.RequirePermissionAsync("accounts.view_history", null, ct);
        var recent = await _db.AuditLogs.Where(l => l.Action.StartsWith("account.") && l.Entity == "User" && l.EntityId != null).OrderByDescending(l => l.At).Take(1000).ToListAsync(ct);
        var cand = recent.Select(r => Guid.TryParse(r.EntityId, out var g) ? g : Guid.Empty).Where(g => g != Guid.Empty).Distinct().ToList();
        var seen = (await (await VisibleUsersAsync(null, ct)).IgnoreQueryFilters().Where(u => cand.Contains(u.Id)).Select(u => u.Id).ToListAsync(ct)).ToHashSet(); // only accounts the caller may see
        var rows = recent.Where(r => Guid.TryParse(r.EntityId, out var g) && seen.Contains(g)).Take(200).ToList();
        var ids = rows.Where(r => r.ActorId != null).Select(r => r.ActorId!.Value).Concat(rows.Select(r => Guid.Parse(r.EntityId!))).Distinct().ToList();
        var us = await _db.Users.IgnoreQueryFilters().Where(u => ids.Contains(u.Id)).Select(u => new { u.Id, u.FullName, u.DisplayName, u.Username, u.LegacyCode, u.Phone, u.Role }).ToDictionaryAsync(u => u.Id, ct);
        string Nm(Guid? i) => i != null && us.TryGetValue(i.Value, out var x) ? (x.DisplayName ?? x.FullName) : "";
        return rows.Select(r => { var t = Guid.Parse(r.EntityId!); us.TryGetValue(t, out var tu); return new AccountHistoryDto(r.Id, r.At, r.Action, r.ActorId, Nm(r.ActorId), t, Nm(t), tu == null ? "" : tu.Username ?? tu.LegacyCode ?? tu.Phone ?? "", tu?.Role ?? "", r.Detail); }).ToList();
    }

    // ------------------------------------------------------------------ helpers
    private async Task<IQueryable<User>> VisibleUsersAsync(Guid? familyId, CancellationToken ct, bool includeSelf = false)
    {
        var s = await _a.ScopeAsync(ct);
        IQueryable<User> q = _db.Users;
        if (s.IsAdmin) { if (familyId.HasValue) q = q.Where(u => _db.FamilyMembers.Any(m => m.UserId == u.Id && m.FamilyId == familyId)); return q; }
        if (s.IsStudent) { var me = s.UserId; return q.Where(u => u.Id == me); }
        var me2 = s.UserId;
        if (s.Role == Roles.Secretary)
        {
            var fams = familyId.HasValue ? (s.FamilyIds.Contains(familyId.Value) ? new HashSet<Guid> { familyId.Value } : new HashSet<Guid>()) : s.FamilyIds;
            return q.Where(u => _db.FamilyMembers.Any(m => m.UserId == u.Id && fams.Contains(m.FamilyId)) || (includeSelf && u.Id == me2));
        }
        var students = await _a.StudentIdsInScopeAsync(familyId, ct);
        return q.Where(u => students.Contains(u.Id) || (includeSelf && u.Id == me2));
    }


    private async Task<User> LoadManageableAsync(Guid id, string permission, CancellationToken ct, bool allowSelfForStaff = false)
    {
        var u = await (await VisibleUsersAsync(null, ct, includeSelf: true)).FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw ApiException.NotFound("Account");
        var s = await _a.ScopeAsync(ct);
        if (s.IsAdmin) return u;
        if (u.Id == s.UserId) { if (allowSelfForStaff && !s.IsStudent) return u; throw ApiException.Forbidden("You cannot modify your own account here."); }
        var famId = await _db.FamilyMembers.Where(m => m.UserId == id).Select(m => (Guid?)m.FamilyId).FirstOrDefaultAsync(ct);
        await _a.RequirePermissionAsync(permission, famId, ct);
        if (Roles.Rank(u.Role) >= Roles.Rank(s.Role)) throw ApiException.Forbidden("You can only manage accounts below your own role.");
        return u;
    }


    private static string? Clean(string? v) => string.IsNullOrWhiteSpace(v) ? null : v.Trim();

    private static void EnsureRequired(string? value, string field, int maxLength)
    {
        if (string.IsNullOrWhiteSpace(value)) throw ApiException.Validation(field, "This field is required.");
        if (value.Trim().Length > maxLength) throw ApiException.Validation(field, $"This field cannot exceed {maxLength} characters.");
    }

    public static string Generate()
    {
        const string letters = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz"; const string digits = "23456789";
        var chars = new List<char>();
        for (var i = 0; i < 6; i++) chars.Add(letters[RandomNumberGenerator.GetInt32(letters.Length)]);
        for (var i = 0; i < 4; i++) chars.Add(digits[RandomNumberGenerator.GetInt32(digits.Length)]);
        return new string(chars.OrderBy(_ => RandomNumberGenerator.GetInt32(1000)).ToArray());
    }
}
