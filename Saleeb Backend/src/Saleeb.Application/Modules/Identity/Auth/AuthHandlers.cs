using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Identity.Contracts;
using Saleeb.Application.Modules.Identity.Football;
using Saleeb.Application.Modules.Identity.Permissions;

namespace Saleeb.Application.Modules.Identity.Auth;

public sealed class LoginHandler(IIdentityDbContext db, IdentitySupport support, IPasswordService pw)
    : ICommandHandler<LoginCommand, AuthResponse>
{
    public async Task<AuthResponse> Handle(LoginCommand command, CancellationToken ct)
    {
        var r = command.Request;
        var u = await support.FindByNationalIdAsync(r.NationalId, ct);
        var invalid = new ApiException(401, "invalid_credentials", "Invalid credentials.");
        if (u == null) { pw.Verify("", r.Password); throw invalid; }
        var now = DateTime.UtcNow;
        if (u.LockedUntil > now) throw new ApiException(423, "locked", "Account is temporarily locked. Try again later.");
        if (!pw.Verify(u.PasswordHash, r.Password))
        {
            // Increment in the database so parallel guesses cannot undercount the lockout.
            var lockUntil = now.AddMinutes(10);
            await db.Users
                .Where(x => x.Id == u.Id && (x.LockedUntil == null || x.LockedUntil <= now))
                .ExecuteUpdateAsync(s => s
                    .SetProperty(x => x.FailedLogins, x => x.FailedLogins + 1 >= 5 ? 0 : x.FailedLogins + 1)
                    .SetProperty(x => x.LockedUntil, x => x.FailedLogins + 1 >= 5 ? lockUntil : x.LockedUntil)
                    .SetProperty(x => x.UpdatedAt, now), ct);
            throw invalid;
        }
        if (u.Status == "pending") throw new ApiException(403, "pending_approval", "Your registration is waiting for approval.");
        if (u.Status == "rejected") throw new ApiException(403, "registration_rejected", u.RegistrationRejectionReason ?? "Your registration was not approved.");
        if (u.Status != "active") throw new ApiException(403, "account_inactive", "This account is not active.");
        var unlocked = await db.Users
            .Where(x => x.Id == u.Id && (x.LockedUntil == null || x.LockedUntil <= now))
            .ExecuteUpdateAsync(s => s
                .SetProperty(x => x.FailedLogins, 0)
                .SetProperty(x => x.LockedUntil, (DateTime?)null)
                .SetProperty(x => x.UpdatedAt, now), ct);
        if (unlocked == 0) throw new ApiException(423, "locked", "Account is temporarily locked. Try again later.");
        return await support.IssueAsync(u, r.DeviceId, ct);
    }
}

public sealed class RefreshTokenHandler(IIdentityDbContext db, IdentitySupport support, ITokenService tokens)
    : ICommandHandler<RefreshTokenCommand, AuthResponse>
{
    public async Task<AuthResponse> Handle(RefreshTokenCommand command, CancellationToken ct)
    {
        var r = command.Request;
        var hash = tokens.Hash(r.RefreshToken);
        var t = await db.RefreshTokens.FirstOrDefaultAsync(x => x.TokenHash == hash, ct);
        if (t == null) throw new ApiException(401, "invalid_token", "Invalid refresh token.");
        if (t.RevokedAt != null)
        {
            // reuse detection -> revoke everything for this user
            await db.RefreshTokens.Where(x => x.UserId == t.UserId && x.RevokedAt == null).ExecuteUpdateAsync(s => s.SetProperty(x => x.RevokedAt, DateTime.UtcNow), ct);
            throw new ApiException(401, "token_reused", "Refresh token was already used.");
        }
        if (t.ExpiresAt < DateTime.UtcNow) throw new ApiException(401, "token_expired", "Refresh token expired.");
        var u = await db.Users.FirstOrDefaultAsync(x => x.Id == t.UserId, ct);
        if (u == null || u.Status != "active") throw new ApiException(401, "invalid_token", "Account is not active.");
        var now = DateTime.UtcNow;
        var revoked = await db.RefreshTokens
            .Where(x => x.Id == t.Id && x.RevokedAt == null)
            .ExecuteUpdateAsync(s => s.SetProperty(x => x.RevokedAt, now), ct);
        if (revoked == 0) throw new ApiException(401, "invalid_token", "Invalid refresh token.");
        return await support.IssueAsync(u, r.DeviceId ?? t.DeviceId, ct, t);
    }
}

public sealed class LogoutHandler(IIdentityDbContext db, ITokenService tokens)
    : ICommandHandler<LogoutCommand, ApiResult>
{
    public async Task<ApiResult> Handle(LogoutCommand command, CancellationToken ct)
    {
        var hash = tokens.Hash(command.Request.RefreshToken);
        await db.RefreshTokens.Where(x => x.TokenHash == hash && x.RevokedAt == null).ExecuteUpdateAsync(s => s.SetProperty(x => x.RevokedAt, DateTime.UtcNow), ct);
        return ApiResult.NoContent();
    }
}

public sealed class RegisterStudentHandler(StudentRegistrationFactory factory)
    : ICommandHandler<RegisterStudentCommand, ApiResult>
{
    public Task<ApiResult> Handle(RegisterStudentCommand command, CancellationToken ct) => factory.RegisterAsync(command.Request, ct);
}

public sealed class GetGradesHandler(IIdentityDbContext db) : IQueryHandler<GetGradesQuery, List<IdName>>
{
    public async Task<List<IdName>> Handle(GetGradesQuery query, CancellationToken ct)
    {
        var rows = await (from s in db.Stages join f in db.Families on s.FamilyId equals f.Id where f.Enabled && s.Status == "active" orderby f.Name, s.Order select new IdName(s.Id, f.Name + " · " + s.Name)).Take(500).ToListAsync(ct);
        return rows;
    }
}

public sealed class GetGroupsForGradeHandler(IIdentityDbContext db) : IQueryHandler<GetGroupsForGradeQuery, List<GroupOption>>
{
    public async Task<List<GroupOption>> Handle(GetGroupsForGradeQuery query, CancellationToken ct)
    {
        var stage = await db.Stages.AsNoTracking().Where(s => s.Id == query.GradeId && s.Status == "active")
            .Select(s => new { s.Id, s.FamilyId }).FirstOrDefaultAsync(ct)
            ?? throw ApiException.NotFound("Academic year");
        if (!await db.Families.AnyAsync(f => f.Id == stage.FamilyId && f.Enabled, ct))
            throw ApiException.NotFound("Academic year");
        return await db.Groups.AsNoTracking().Where(g => g.StageId == stage.Id && g.FamilyId == stage.FamilyId && g.Status == "active")
            .OrderBy(g => g.Order).ThenBy(g => g.Name)
            .Select(g => new GroupOption(g.Id, g.Name, g.NameEn)).Take(200).ToListAsync(ct);
    }
}

public sealed class GetFootballTeamsHandler(IIdentityDbContext db) : IQueryHandler<GetFootballTeamsQuery, List<FootballTeamOption>>
{
    public async Task<List<FootballTeamOption>> Handle(GetFootballTeamsQuery query, CancellationToken ct)
    {
        var category = (query.Category ?? "").Trim().ToLowerInvariant();
        if (category is not ("egyptian" or "international"))
            throw ApiException.Validation("category", "Category must be egyptian or international.");
        // The international list is an explicitly curated worldwide top 150.
        // Older national-team rows and other clubs stay stored for existing references,
        // but are not presented as registration choices.
        var teamsQuery = db.FootballTeams.Where(t => t.Category == category && t.Kind == "club");
        if (category == "international")
        {
            var topIds = InternationalFootballClubCatalog.Top150Ids.ToArray();
            teamsQuery = teamsQuery.Where(t => topIds.Contains(t.Id));
        }
        var term = (query.Search ?? "").Trim();
        if (term.Length > 100) term = term[..100];
        var teams = await teamsQuery.OrderBy(t => t.Country).ThenBy(t => t.Name)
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
}

public sealed class GetMeHandler(IIdentityDbContext db, IAccessService access, IQrTokenService qr)
    : IQueryHandler<GetMeQuery, AppUserDto>
{
    public async Task<AppUserDto> Handle(GetMeQuery query, CancellationToken ct)
    {
        var u = await db.Users.FirstAsync(x => x.Id == access.UserId, ct);
        return await UserMapper.ToDtoAsync(db, u, ct, qr);
    }
}

public sealed class GetMyQrHandler(IIdentityDbContext db, IAccessService access, IQrTokenService qr)
    : IQueryHandler<GetMyQrQuery, UserQrDto>
{
    public async Task<UserQrDto> Handle(GetMyQrQuery query, CancellationToken ct)
    {
        var u = await db.Users.FirstAsync(x => x.Id == access.UserId, ct);
        var now = DateTime.UtcNow;
        return new UserQrDto(u.Id, u.Role, u.FullName, u.NationalId, qr.Issue(u.Id, now), now, now.AddSeconds(IdentityConstants.UserQrValiditySeconds));
    }
}

public sealed class ChangePasswordHandler(IIdentityDbContext db, IdentitySupport support, IPasswordService pw, IAccessService access, IAuthStateCache auth)
    : ICommandHandler<ChangePasswordCommand, AuthResponse>
{
    public async Task<AuthResponse> Handle(ChangePasswordCommand command, CancellationToken ct)
    {
        var r = command.Request;
        if (r.Next != r.Confirm) throw ApiException.Validation("confirm", "Passwords do not match.");
        var u = await db.Users.FirstAsync(x => x.Id == access.UserId, ct);
        if (!pw.Verify(u.PasswordHash, r.Current)) throw ApiException.Validation("current", "Current password is incorrect.");
        pw.Validate(r.Next);
        if (pw.Verify(u.PasswordHash, r.Next)) throw ApiException.Validation("next", "New password must differ from the current one.");
        u.PasswordHash = pw.Hash(r.Next); u.MustChangePassword = false; u.CredentialVersion++;
        await db.RefreshTokens.Where(x => x.UserId == u.Id && x.RevokedAt == null).ExecuteUpdateAsync(s => s.SetProperty(x => x.RevokedAt, DateTime.UtcNow), ct);
        db.AuditLogs.Add(new AuditLog { ActorId = u.Id, Action = "password.change", Entity = "User", EntityId = u.Id.ToString() });
        await db.SaveChangesAsync(ct); auth.Invalidate(u.Id);
        return await support.IssueAsync(u, null, ct);
    }
}

public sealed class RequestPasswordResetHandler(IdentitySupport support, IIdentityDbContext db, RecoveryDeliveryOptions recoveryDelivery, IRecoverySender recoverySender)
    : ICommandHandler<RequestPasswordResetCommand, RecoveryCodeDto>
{
    public async Task<RecoveryCodeDto> Handle(RequestPasswordResetCommand command, CancellationToken ct)
    {
        var r = command.Request;
        var u = await support.FindByIdentifierAsync(r.Identifier, ct);
        // Same answer for unknown accounts so the endpoint cannot probe for users.
        if (u == null) return new RecoveryCodeDto(null);
        var key = IdentitySupport.RecoveryKey(u.Id);
        var row = await db.AppSettings.FirstOrDefaultAsync(s => s.Key == key, ct);
        var existing = row == null ? null : IdentitySupport.ReadRecovery(row.Json);
        var now = DateTime.UtcNow;
        // Non-demo requests are throttled per account so a stolen identifier cannot be used to
        // flood a phone/email. Demo mode keeps issuing the documented fixed code for tests.
        if (!support.Recovery.DemoMode && recoveryDelivery.CooldownSeconds > 0 && existing?.IssuedAt is DateTime issued &&
            issued > now.AddSeconds(-recoveryDelivery.CooldownSeconds) && existing.ExpiresAt > now)
            return new RecoveryCodeDto(null);
        var code = support.Recovery.DemoMode ? IdentitySupport.DemoRecoveryCode : System.Security.Cryptography.RandomNumberGenerator.GetInt32(0, 1000000).ToString("D6");
        var payload = IdentitySupport.WriteRecovery(new RecoveryPayload(IdentitySupport.RecoveryHash(u.Id, code), now.Add(IdentitySupport.RecoveryLifetime), 0, now));
        if (row == null) db.AppSettings.Add(new AppSetting { Key = key, Json = payload });
        else { row.Json = payload; row.UpdatedAt = now; row.IsDeleted = false; }
        db.AuditLogs.Add(new AuditLog { ActorId = u.Id, Action = "password.recovery.requested", Entity = "User", EntityId = u.Id.ToString() });
        await db.SaveChangesAsync(ct);
        if (support.Recovery.DemoMode) return new RecoveryCodeDto(code);

        RecoveryDeliveryResult delivery;
        try
        {
            delivery = await recoverySender.SendAsync(u, code, CancellationToken.None);
        }
        catch (Exception)
        {
            delivery = new RecoveryDeliveryResult(false, "unknown", RecoveryDeliveryResult.Failed);
        }
        db.AuditLogs.Add(new AuditLog
        {
            ActorId = null,
            Action = delivery.Delivered ? "password.recovery.delivered" : "password.recovery.delivery_failed",
            Entity = "User",
            EntityId = u.Id.ToString(),
            Detail = delivery.Channel + ":" + delivery.Outcome,
        });
        try { await db.SaveChangesAsync(CancellationToken.None); }
        catch (DbUpdateException) { /* delivery audit must not fail the generic response */ }
        // The code is never returned in non-demo environments; it only travels through the provider.
        return new RecoveryCodeDto(null);
    }
}

public sealed class ConfirmPasswordResetHandler(IdentitySupport support, IIdentityDbContext db, IPasswordService pw, IAuthStateCache auth)
    : ICommandHandler<ConfirmPasswordResetCommand, ApiResult>
{
    public async Task<ApiResult> Handle(ConfirmPasswordResetCommand command, CancellationToken ct)
    {
        var r = command.Request;
        var invalid = ApiException.Validation("code", "The recovery code is invalid or has expired.");
        var u = await support.FindByIdentifierAsync(r.Identifier, ct) ?? throw invalid;
        var key = IdentitySupport.RecoveryKey(u.Id);
        var row = await db.AppSettings.FirstOrDefaultAsync(s => s.Key == key, ct);
        var payload = row == null ? null : IdentitySupport.ReadRecovery(row.Json);
        if (payload == null || payload.ExpiresAt <= DateTime.UtcNow || payload.Attempts >= IdentitySupport.RecoveryMaxAttempts) throw invalid;

        var supplied = System.Text.Encoding.UTF8.GetBytes(IdentitySupport.RecoveryHash(u.Id, r.Code));
        var expected = System.Text.Encoding.UTF8.GetBytes(payload.Hash);
        if (supplied.Length != expected.Length || !System.Security.Cryptography.CryptographicOperations.FixedTimeEquals(supplied, expected))
        {
            payload = payload with { Attempts = payload.Attempts + 1 };
            row!.Json = IdentitySupport.WriteRecovery(payload);
            await db.SaveChangesAsync(ct);
            throw invalid;
        }

        pw.Validate(r.NewPassword);
        u.PasswordHash = pw.Hash(r.NewPassword);
        u.MustChangePassword = false;
        u.CredentialVersion++;
        u.FailedLogins = 0;
        u.LockedUntil = null;
        row!.Json = "{}";
        row.IsDeleted = true;
        await db.RefreshTokens.Where(x => x.UserId == u.Id && x.RevokedAt == null).ExecuteUpdateAsync(s => s.SetProperty(x => x.RevokedAt, DateTime.UtcNow), ct);
        db.AuditLogs.Add(new AuditLog { ActorId = u.Id, Action = "password.recovery.completed", Entity = "User", EntityId = u.Id.ToString() });
        await db.SaveChangesAsync(ct);
        auth.Invalidate(u.Id);
        return ApiResult.NoContent();
    }
}
