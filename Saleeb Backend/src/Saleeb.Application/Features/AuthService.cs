using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;

namespace Saleeb.Application.Features;

public interface IAuthService
{
    Task<AuthResponse> Login(LoginRequest r, CancellationToken ct);
    Task<AuthResponse> Refresh(RefreshRequest r, CancellationToken ct);
    Task<ApiResult> Logout(RefreshRequest r, CancellationToken ct);
    Task<RegistrationSubmittedDto> Register(RegisterRequest r, CancellationToken ct);
    Task<List<IdName>> Grades(CancellationToken ct);
    Task<List<GroupOption>> GroupsForGrade(Guid gradeId, CancellationToken ct);
    Task<List<FootballTeamOption>> FootballTeams(string category, string? search, CancellationToken ct);
    Task<AppUserDto> Me(CancellationToken ct);
    Task<UserQrDto> MeQr(CancellationToken ct);
    Task<AuthResponse> ChangePassword(ChangePasswordRequest r, CancellationToken ct);
    Task<RecoveryCodeDto> RequestPasswordReset(RecoveryRequestDto r, CancellationToken ct);
    Task<ApiResult> ConfirmPasswordReset(RecoveryConfirmRequest r, CancellationToken ct);
}

public sealed class AuthService : ServiceBase, IAuthService
{
    private readonly IAppDbContext _db;
 private readonly ITokenService _tokens;
 private readonly IPasswordService _pw;
 private readonly IAccessService _access;
 private readonly IAuthStateCache _auth;
 private readonly RecoveryOptions _recovery;
    private readonly IQrTokenService _qr;

    /// <summary>How long the personal account QR code stays valid (refreshed by the app before it expires).</summary>
    public const int UserQrValiditySeconds = 120;

    public AuthService(IAppDbContext db, ITokenService t, IPasswordService pw, IAccessService a, IAuthStateCache auth, RecoveryOptions recovery, IQrTokenService qr) { _db = db; _tokens = t; _pw = pw; _access = a; _auth = auth; _recovery = recovery; _qr = qr; }

    public async Task<AuthResponse> Login(LoginRequest r, CancellationToken ct)
    {
        var u = await FindByNationalIdAsync(r.NationalId, ct);
        var invalid = new ApiException(401, "invalid_credentials", "Invalid credentials.");
        if (u == null) { _pw.Verify("", r.Password); throw invalid; }
        if (u.LockedUntil > DateTime.UtcNow) throw new ApiException(423, "locked", "Account is temporarily locked. Try again later.");
        if (!_pw.Verify(u.PasswordHash, r.Password))
        {
            u.FailedLogins++;
            if (u.FailedLogins >= 5) { u.LockedUntil = DateTime.UtcNow.AddMinutes(10); u.FailedLogins = 0; }
            await _db.SaveChangesAsync(ct);
            throw invalid;
        }
        if (u.Status == "pending") throw new ApiException(403, "pending_approval", "Your registration is waiting for approval.");
        if (u.Status == "rejected") throw new ApiException(403, "registration_rejected", u.RegistrationRejectionReason ?? "Your registration was not approved.");
        if (u.Status != "active") throw new ApiException(403, "account_inactive", "This account is not active.");
        u.FailedLogins = 0; u.LockedUntil = null;
        return await IssueAsync(u, r.DeviceId, ct);
    }

    public async Task<AuthResponse> Refresh(RefreshRequest r, CancellationToken ct)
    {
        var hash = _tokens.Hash(r.RefreshToken);
        var t = await _db.RefreshTokens.FirstOrDefaultAsync(x => x.TokenHash == hash, ct);
        if (t == null) throw new ApiException(401, "invalid_token", "Invalid refresh token.");
        if (t.RevokedAt != null)
        {
            // reuse detection → revoke everything for this user
            await _db.RefreshTokens.Where(x => x.UserId == t.UserId && x.RevokedAt == null).ExecuteUpdateAsync(s => s.SetProperty(x => x.RevokedAt, DateTime.UtcNow), ct);
            throw new ApiException(401, "token_reused", "Refresh token was already used.");
        }
        if (t.ExpiresAt < DateTime.UtcNow) throw new ApiException(401, "token_expired", "Refresh token expired.");
        var u = await _db.Users.FirstOrDefaultAsync(x => x.Id == t.UserId, ct);
        if (u == null || u.Status != "active") throw new ApiException(401, "invalid_token", "Account is not active.");
        t.RevokedAt = DateTime.UtcNow;
        var res = await IssueAsync(u, r.DeviceId ?? t.DeviceId, ct, t);
        return res;
    }

    public async Task<ApiResult> Logout(RefreshRequest r, CancellationToken ct)
    {
        var hash = _tokens.Hash(r.RefreshToken);
        await _db.RefreshTokens.Where(x => x.TokenHash == hash && x.RevokedAt == null).ExecuteUpdateAsync(s => s.SetProperty(x => x.RevokedAt, DateTime.UtcNow), ct);
        return NoContent();
    }

    public async Task<RegistrationSubmittedDto> Register(RegisterRequest r, CancellationToken ct)
    {
        if (r.FullName.Trim().Split((char[]?)null, StringSplitOptions.RemoveEmptyEntries).Length != 4)
            throw ApiException.Validation("fullName", "Enter the student's full four-part name.");
        _pw.Validate(r.Password);
        var stage = await _db.Stages.Where(s => s.Id == r.GradeId && s.Status == "active").Select(s => new { s.Id, s.FamilyId }).FirstOrDefaultAsync(ct) ?? throw ApiException.Validation("gradeId", "Unknown or inactive stage.");
        if (!await _db.Families.AnyAsync(f => f.Id == stage.FamilyId && f.Enabled, ct)) throw ApiException.Validation("gradeId", "This family is not accepting registrations.");
        if (r.EgyptianFootballTeamId is not Guid egyptianTeamId || r.InternationalFootballTeamId is not Guid internationalTeamId)
            throw ApiException.Validation("footballTeamId", "Choose a team in both football lists.");
        if (!await _db.FootballTeams.AnyAsync(t => t.Id == egyptianTeamId && t.Category == "egyptian" && t.Kind == "club", ct))
            throw ApiException.Validation("egyptianFootballTeamId", "Choose a valid Egyptian football club.");
        if (!await _db.FootballTeams.AnyAsync(t => t.Id == internationalTeamId && t.Category == "international" && t.Kind == "club", ct))
            throw ApiException.Validation("internationalFootballTeamId", "Choose a valid international football club.");
        var phone = r.Phone.Trim();
        if (await _db.Users.AnyAsync(u => u.Phone == phone, ct)) throw ApiException.Conflict("This phone number is already registered.", "duplicate_phone");
        if (r.IsDeacon is null) throw ApiException.Validation("isDeacon", "Choose whether the student is a deacon.");
        if (r.OutsideArea is null) throw ApiException.Validation("outsideArea", "Choose whether the student is outside the area.");
        var nationalId = await ResolveNationalIdAsync(r.NationalId, ct);
        var u = new User
        {
            Role = Roles.Student,
            FullName = r.FullName.Trim(),
            DisplayName = r.FullName.Trim(),
            Phone = phone,
            NationalId = nationalId,
            FatherPhone = r.FatherPhone.Trim(),
            MotherPhone = r.MotherPhone.Trim(),
            WhatsAppPhone = string.IsNullOrWhiteSpace(r.WhatsAppPhone) ? null : r.WhatsAppPhone.Trim(),
            ConfessionFather = r.ConfessionFather.Trim(),
            ConfessionChurch = r.ConfessionChurch.Trim(),
            IsDeacon = r.IsDeacon.Value,
            OutsideArea = r.OutsideArea.Value,
            RegistrationNotes = string.IsNullOrWhiteSpace(r.RegistrationNotes) ? null : r.RegistrationNotes.Trim(),
            EgyptianFootballTeamId = r.EgyptianFootballTeamId,
            InternationalFootballTeamId = r.InternationalFootballTeamId,
            PasswordHash = _pw.Hash(r.Password),
            Status = "active"
        };
        if (r.GroupId is not Guid groupId || !await _db.Groups.AnyAsync(g => g.Id == groupId && g.StageId == stage.Id && g.FamilyId == stage.FamilyId && g.Status == "active", ct))
            throw ApiException.Validation("groupId", "Choose a valid class in the selected academic year.");
        u.Status = "pending";
        _db.Users.Add(u);
        _db.FamilyMembers.Add(new FamilyMember { FamilyId = stage.FamilyId, UserId = u.Id, RoleInFamily = Roles.Student });
        _db.GroupAssignments.Add(new GroupAssignment { GroupId = groupId, UserId = u.Id, AssignmentRole = "student", CreatedBy = null });
        _db.AuditLogs.Add(new AuditLog { ActorId = null, Action = "student.registration.submit", Entity = "User", EntityId = u.Id.ToString(), Detail = $"family:{stage.FamilyId};group:{groupId}" });
        await _db.SaveChangesAsync(ct);
        return new RegistrationSubmittedDto(u.Id, u.FullName, nationalId, u.Status);
    }

    public async Task<List<IdName>> Grades(CancellationToken ct)
    {
        var rows = await (from s in _db.Stages join f in _db.Families on s.FamilyId equals f.Id where f.Enabled && s.Status == "active" orderby f.Name, s.Order select new IdName(s.Id, f.Name + " · " + s.Name)).Take(500).ToListAsync(ct);
        return rows;
    }

    public async Task<List<GroupOption>> GroupsForGrade(Guid gradeId, CancellationToken ct)
    {
        var stage = await _db.Stages.AsNoTracking().Where(s => s.Id == gradeId && s.Status == "active")
            .Select(s => new { s.Id, s.FamilyId }).FirstOrDefaultAsync(ct)
            ?? throw ApiException.NotFound("Academic year");
        if (!await _db.Families.AnyAsync(f => f.Id == stage.FamilyId && f.Enabled, ct))
            throw ApiException.NotFound("Academic year");
        return await _db.Groups.AsNoTracking().Where(g => g.StageId == stage.Id && g.FamilyId == stage.FamilyId && g.Status == "active")
            .OrderBy(g => g.Order).ThenBy(g => g.Name)
            .Select(g => new GroupOption(g.Id, g.Name, g.NameEn)).Take(200).ToListAsync(ct);
    }

    public async Task<List<FootballTeamOption>> FootballTeams(string category, string? search, CancellationToken ct)
    {
        category = (category ?? "").Trim().ToLowerInvariant();
        if (category is not ("egyptian" or "international"))
            throw ApiException.Validation("category", "Category must be egyptian or international.");
        // The international list is an explicitly curated worldwide top 150.
        // Older national-team rows and other clubs stay stored for existing references,
        // but are not presented as registration choices.
        var query = _db.FootballTeams.Where(t => t.Category == category && t.Kind == "club");
        if (category == "international")
        {
            var topIds = InternationalFootballClubCatalog.Top150Ids.ToArray();
            query = query.Where(t => topIds.Contains(t.Id));
        }
        var term = (search ?? "").Trim();
        if (term.Length > 100) term = term[..100];
        var teams = await query.OrderBy(t => t.Country).ThenBy(t => t.Name)
            .Select(t => new { t.Id, t.Name, t.Country, t.Kind })
            .Take(5000).ToListAsync(ct);
        var translations = FootballClubLocalization.ById;
        var prestigeRanks = FootballClubPrestigeRanking.ById;
        IEnumerable<FootballTeamOption> options = teams.Select(team =>
        {
            var translated = translations.GetValueOrDefault(team.Id);
            return new FootballTeamOption(
                team.Id,
                team.Name,
                team.Country,
                team.Kind,
                translated?.NameAr ?? team.Name,
                translated?.CountryAr ?? team.Country,
                $"assets/football/clubs/{team.Id:D}.webp");
        }).OrderBy(team => prestigeRanks.GetValueOrDefault(team.Id, int.MaxValue));
        if (term.Length > 0)
        {
            options = options.Where(team =>
                team.Name.Contains(term, StringComparison.OrdinalIgnoreCase) ||
                team.Country.Contains(term, StringComparison.OrdinalIgnoreCase) ||
                team.NameAr.Contains(term, StringComparison.OrdinalIgnoreCase) ||
                team.CountryAr.Contains(term, StringComparison.OrdinalIgnoreCase));
        }
        return options.ToList();
    }

    public async Task<AppUserDto> Me(CancellationToken ct)
    {
        var u = await _db.Users.FirstAsync(x => x.Id == _access.UserId, ct);
        return await UserMapper.ToDtoAsync(_db, u, ct, _qr);
    }

    public async Task<UserQrDto> MeQr(CancellationToken ct)
    {
        var u = await _db.Users.FirstAsync(x => x.Id == _access.UserId, ct);
        var now = DateTime.UtcNow;
        return new UserQrDto(u.Id, u.Role, u.FullName, u.NationalId, _qr.Issue(u.Id, now), now, now.AddSeconds(UserQrValiditySeconds));
    }

    public async Task<AuthResponse> ChangePassword(ChangePasswordRequest r, CancellationToken ct)
    {
        if (r.Next != r.Confirm) throw ApiException.Validation("confirm", "Passwords do not match.");
        var u = await _db.Users.FirstAsync(x => x.Id == _access.UserId, ct);
        if (!_pw.Verify(u.PasswordHash, r.Current)) throw ApiException.Validation("current", "Current password is incorrect.");
        _pw.Validate(r.Next);
        if (_pw.Verify(u.PasswordHash, r.Next)) throw ApiException.Validation("next", "New password must differ from the current one.");
        u.PasswordHash = _pw.Hash(r.Next); u.MustChangePassword = false; u.CredentialVersion++;
        await _db.RefreshTokens.Where(x => x.UserId == u.Id && x.RevokedAt == null).ExecuteUpdateAsync(s => s.SetProperty(x => x.RevokedAt, DateTime.UtcNow), ct);
        _db.AuditLogs.Add(new AuditLog { ActorId = u.Id, Action = "password.change", Entity = "User", EntityId = u.Id.ToString() });
        await _db.SaveChangesAsync(ct); _auth.Invalidate(u.Id);
        return await IssueAsync(u, null, ct);
    }


    // ---------------------------------------------------------------- self-service password recovery (6-digit code)
    // Storage is one AppSetting per account (`auth.recovery.<userId>`): only the salted hash of the code, its expiry
    // and the failed-attempt counter. Requesting a new code replaces the old one; confirming consumes it.

    public const string RecoveryKeyPrefix = "auth.recovery.";
    private static readonly TimeSpan RecoveryLifetime = TimeSpan.FromMinutes(10);
    private const int RecoveryMaxAttempts = 5;
    private const string DemoRecoveryCode = "123456";

    private sealed record RecoveryPayload(string Hash, DateTime ExpiresAt, int Attempts);

    private static string RecoveryKey(Guid userId) => RecoveryKeyPrefix + userId;
    private static string RecoveryHash(Guid userId, string code)
    {
        var bytes = System.Text.Encoding.UTF8.GetBytes(userId.ToString("N") + ":" + code.Trim());
        return Convert.ToHexString(System.Security.Cryptography.SHA256.HashData(bytes));
    }

    /// <summary>Login is exclusively by a 14-digit National ID.</summary>
    private async Task<User?> FindByNationalIdAsync(string nationalId, CancellationToken ct)
    {
        var id = (nationalId ?? "").Trim();
        if (!NationalIdRules.IsValid(id)) return null;
        return await _db.Users.FirstOrDefaultAsync(x => x.NationalId == id, ct);
    }

    /// <summary>Password recovery can still locate accounts using the contact/account identifier entered for recovery; this is not accepted by login.</summary>
    private async Task<User?> FindByIdentifierAsync(string identifier, CancellationToken ct)
    {
        var id = (identifier ?? "").Trim();
        if (id.Length == 0) return null;
        var byNationalId = await _db.Users.FirstOrDefaultAsync(x => x.NationalId == id, ct);
        if (byNationalId != null || !_recovery.AllowLegacyIdentifiers) return byNationalId;
        var lower = id.ToLowerInvariant();
        return await _db.Users.FirstOrDefaultAsync(x => x.Phone == id || (x.Email != null && x.Email.ToLower() == lower) || (x.Username != null && x.Username.ToLower() == lower) || (x.LegacyCode != null && x.LegacyCode.ToLower() == lower), ct);
    }

    /// <summary>Uses the supplied 14-digit National ID when present (rejecting duplicates) or generates a unique one for self-registration.</summary>
    private Task<string> ResolveNationalIdAsync(string? supplied, CancellationToken ct) => NationalIdRules.ResolveNewAsync(_db, supplied, ct);

    private static RecoveryPayload? ReadRecovery(string? json)
    {
        if (string.IsNullOrWhiteSpace(json)) return null;
        try { return System.Text.Json.JsonSerializer.Deserialize<RecoveryPayload>(json); }
        catch (System.Text.Json.JsonException) { return null; }
    }

    private static string WriteRecovery(RecoveryPayload p) => System.Text.Json.JsonSerializer.Serialize(p);

    public async Task<RecoveryCodeDto> RequestPasswordReset(RecoveryRequestDto r, CancellationToken ct)
    {
        var u = await FindByIdentifierAsync(r.Identifier, ct);
        // Same answer for unknown accounts so the endpoint cannot probe for users.
        if (u == null) return new RecoveryCodeDto(null);
        var code = _recovery.DemoMode ? DemoRecoveryCode : System.Security.Cryptography.RandomNumberGenerator.GetInt32(0, 1000000).ToString("D6");
        var payload = WriteRecovery(new RecoveryPayload(RecoveryHash(u.Id, code), DateTime.UtcNow.Add(RecoveryLifetime), 0));
        var key = RecoveryKey(u.Id);
        var row = await _db.AppSettings.FirstOrDefaultAsync(s => s.Key == key, ct);
        if (row == null) _db.AppSettings.Add(new AppSetting { Key = key, Json = payload });
        else { row.Json = payload; row.UpdatedAt = DateTime.UtcNow; row.IsDeleted = false; }
        _db.AuditLogs.Add(new AuditLog { ActorId = u.Id, Action = "password.recovery.requested", Entity = "User", EntityId = u.Id.ToString() });
        await _db.SaveChangesAsync(ct);
        return new RecoveryCodeDto(_recovery.DemoMode ? code : null);
    }

    public async Task<ApiResult> ConfirmPasswordReset(RecoveryConfirmRequest r, CancellationToken ct)
    {
        var invalid = ApiException.Validation("code", "The recovery code is invalid or has expired.");
        var u = await FindByIdentifierAsync(r.Identifier, ct) ?? throw invalid;
        var key = RecoveryKey(u.Id);
        var row = await _db.AppSettings.FirstOrDefaultAsync(s => s.Key == key, ct);
        var payload = row == null ? null : ReadRecovery(row.Json);
        if (payload == null || payload.ExpiresAt <= DateTime.UtcNow || payload.Attempts >= RecoveryMaxAttempts) throw invalid;

        var supplied = System.Text.Encoding.UTF8.GetBytes(RecoveryHash(u.Id, r.Code));
        var expected = System.Text.Encoding.UTF8.GetBytes(payload.Hash);
        if (supplied.Length != expected.Length || !System.Security.Cryptography.CryptographicOperations.FixedTimeEquals(supplied, expected))
        {
            payload = payload with { Attempts = payload.Attempts + 1 };
            row!.Json = WriteRecovery(payload);
            await _db.SaveChangesAsync(ct);
            throw invalid;
        }

        _pw.Validate(r.NewPassword);
        u.PasswordHash = _pw.Hash(r.NewPassword);
        u.MustChangePassword = false;
        u.CredentialVersion++;
        u.FailedLogins = 0;
        u.LockedUntil = null;
        row!.Json = "{}";
        row.IsDeleted = true;
        await _db.RefreshTokens.Where(x => x.UserId == u.Id && x.RevokedAt == null).ExecuteUpdateAsync(s => s.SetProperty(x => x.RevokedAt, DateTime.UtcNow), ct);
        _db.AuditLogs.Add(new AuditLog { ActorId = u.Id, Action = "password.recovery.completed", Entity = "User", EntityId = u.Id.ToString() });
        await _db.SaveChangesAsync(ct);
        _auth.Invalidate(u.Id);
        return NoContent();
    }

    private async Task<AuthResponse> IssueAsync(User u, string? deviceId, CancellationToken ct, RefreshToken? replaced = null)
    {
        var (token, hash) = _tokens.NewRefreshToken();
        var rt = new RefreshToken { UserId = u.Id, TokenHash = hash, DeviceId = deviceId, ExpiresAt = DateTime.UtcNow.AddDays(_tokens.RefreshDays) };
        _db.RefreshTokens.Add(rt);
        if (replaced != null) replaced.ReplacedByTokenId = rt.Id;
        await _db.SaveChangesAsync(ct);
        return new AuthResponse(await UserMapper.ToDtoAsync(_db, u, ct, _qr), _tokens.CreateAccessToken(u), token, _tokens.AccessSeconds);
    }
}
