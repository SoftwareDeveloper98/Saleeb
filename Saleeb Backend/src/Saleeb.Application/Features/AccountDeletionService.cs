using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;

namespace Saleeb.Application.Features;

public sealed record DeleteAccountRequest(
    [property: System.ComponentModel.DataAnnotations.Required, System.ComponentModel.DataAnnotations.StringLength(128)] string Password,
    bool Confirm);

public interface IAccountDeletionService
{
    /// <summary>Self-service account deletion: verifies the current password, revokes sessions and irreversibly de-identifies personal data.</summary>
    Task<ApiResult> DeleteOwnAccount(DeleteAccountRequest request, CancellationToken ct);
}

/// <summary>
/// In-app account deletion (Google Play / App Store requirement). The user row is retained with an
/// unusable credential (audit/legal retention) while profile fields, media assets, posts, comments,
/// messages, friendships, memberships and device tokens are de-identified or soft-deleted.
/// </summary>
public sealed class AccountDeletionService : ServiceBase, IAccountDeletionService
{
    private readonly IAppDbContext _db;
    private readonly IAccessService _a;
    private readonly IPasswordService _pw;
    private readonly IAuthStateCache _auth;
    private readonly StorageOptions _st;
    private readonly ILogger<AccountDeletionService> _log;

    public AccountDeletionService(
        IAppDbContext db,
        IAccessService a,
        IPasswordService pw,
        IAuthStateCache auth,
        IOptions<StorageOptions> st,
        ILogger<AccountDeletionService> log)
    {
        _db = db;
        _a = a;
        _pw = pw;
        _auth = auth;
        _st = st.Value;
        _log = log;
    }

    public async Task<ApiResult> DeleteOwnAccount(DeleteAccountRequest request, CancellationToken ct)
    {
        if (!request.Confirm) throw ApiException.Validation("confirm", "Confirm that you want to delete your account.");
        if (string.IsNullOrEmpty(request.Password)) throw ApiException.Validation("password", "Password is required.");

        var s = await _a.ScopeAsync(ct);
        var id = s.UserId;
        var u = await _db.Users.FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw ApiException.NotFound("Account");
        if (!_pw.Verify(u.PasswordHash, request.Password))
            throw new ApiException(401, "invalid_credentials", "Invalid password.");

        var now = DateTime.UtcNow;

        // Scratch credentials: the account can never be signed into again and the original hash is discarded.
        u.PasswordHash = _pw.Hash(Guid.NewGuid().ToString("N") + Guid.NewGuid().ToString("N"));
        u.MustChangePassword = true;
        u.Status = "inactive";
        u.CredentialVersion++;
        u.FailedLogins = 0;
        u.LockedUntil = null;
        u.FullName = "Deleted account";
        u.DisplayName = "Deleted account";
        u.Phone = null;
        u.Email = null;
        u.Username = null;
        // Replace the unique National ID with an opaque tombstone so it can never be reused to sign in.
        u.NationalId = "del-" + id.ToString("N")[..20];
        u.Avatar = null;
        u.PendingAvatar = null;
        u.BirthDate = null;
        u.Bio = null;
        u.BioEn = null;
        u.ConfessionFather = null;
        u.ConfessionFatherEn = null;
        u.ConfessionChurch = null;
        u.ConfessionChurchEn = null;
        u.GuardianName = null;
        u.FatherPhone = null;
        u.MotherPhone = null;
        u.WhatsAppPhone = null;
        u.GuardianPhone = null;
        u.RegistrationNotes = null;
        u.RegistrationRejectionReason = null;
        u.RegistrationReviewedBy = null;
        u.RegistrationReviewedAt = null;
        u.ServiceClass = null;
        u.ServiceClassYear = null;
        u.AddressBuilding = null;
        u.AddressStreet = null;
        u.AddressBranchesFrom = null;
        u.AddressLandmark = null;
        u.AddressFloor = null;
        u.AddressApartment = null;
        u.IsDeacon = false;
        u.OutsideArea = false;
        u.TalentsJson = null;
        u.LegacyCode = null;
        u.EgyptianFootballTeamId = null;
        u.InternationalFootballTeamId = null;
        u.UpdatedAt = now;

        // Sessions, devices and memberships.
        await _db.RefreshTokens.Where(x => x.UserId == id && x.RevokedAt == null)
            .ExecuteUpdateAsync(q => q.SetProperty(x => x.RevokedAt, now).SetProperty(x => x.IsDeleted, true), ct);
        await _db.DeviceTokens.Where(x => x.UserId == id)
            .ExecuteUpdateAsync(q => q.SetProperty(x => x.IsDeleted, true).SetProperty(x => x.Enabled, false).SetProperty(x => x.Token, ""), ct);
        await _db.FamilyMembers.Where(x => x.UserId == id)
            .ExecuteUpdateAsync(q => q.SetProperty(x => x.IsDeleted, true).SetProperty(x => x.UpdatedAt, now), ct);
        await _db.GroupAssignments.Where(x => x.UserId == id)
            .ExecuteUpdateAsync(q => q.SetProperty(x => x.IsDeleted, true).SetProperty(x => x.To, now).SetProperty(x => x.UpdatedAt, now), ct);
        await _db.Friendships.Where(x => x.RequesterId == id || x.ReceiverId == id)
            .ExecuteUpdateAsync(q => q.SetProperty(x => x.IsDeleted, true).SetProperty(x => x.Status, "ended"), ct);
        await _db.UserBlocks.Where(x => x.BlockerId == id || x.BlockedId == id)
            .ExecuteUpdateAsync(q => q.SetProperty(x => x.IsDeleted, true), ct);
        await _db.StudentPublishGrants.Where(x => x.StudentId == id)
            .ExecuteUpdateAsync(q => q.SetProperty(x => x.IsDeleted, true), ct);
        await _db.EventRegistrations.Where(x => x.UserId == id)
            .ExecuteUpdateAsync(q => q.SetProperty(x => x.IsDeleted, true), ct);
        await _db.Notifications.Where(x => x.UserId == id)
            .ExecuteUpdateAsync(q => q.SetProperty(x => x.IsDeleted, true), ct);
        await _db.PushOutboxMessages.Where(x => x.UserId == id)
            .ExecuteUpdateAsync(q => q.SetProperty(x => x.IsDeleted, true)
                .SetProperty(x => x.Status, "dead")
                .SetProperty(x => x.LastError, "account_deleted")
                .SetProperty(x => x.LockedUntil, (DateTime?)null)
                .SetProperty(x => x.LockOwner, (string?)null)
                .SetProperty(x => x.UpdatedAt, now), ct);
        await _db.PasswordResetRequests.Where(x => x.TargetUserId == id && x.Status == "pending")
            .ExecuteUpdateAsync(q => q.SetProperty(x => x.Status, "cancelled").SetProperty(x => x.Resolution, "account_deleted").SetProperty(x => x.ProcessedAt, now), ct);
        await _db.UserConsents.Where(x => x.UserId == id)
            .ExecuteUpdateAsync(q => q.SetProperty(x => x.IsDeleted, true).SetProperty(x => x.GuardianName, (string?)null).SetProperty(x => x.GuardianPhone, (string?)null), ct);

        // User-generated content: soft-delete and clear personal text/media.
        await _db.Posts.Where(x => x.AuthorId == id)
            .ExecuteUpdateAsync(q => q.SetProperty(x => x.IsDeleted, true).SetProperty(x => x.Status, "hidden")
                .SetProperty(x => x.Text, (string?)null).SetProperty(x => x.TextEn, (string?)null)
                .SetProperty(x => x.MediaUrl, (string?)null).SetProperty(x => x.ThumbnailUrl, (string?)null), ct);
        await _db.PostComments.Where(x => x.AuthorId == id)
            .ExecuteUpdateAsync(q => q.SetProperty(x => x.IsDeleted, true)
                .SetProperty(x => x.Text, "").SetProperty(x => x.TextAr, (string?)null).SetProperty(x => x.TextEn, (string?)null), ct);
        await _db.PostReactions.Where(x => x.UserId == id)
            .ExecuteUpdateAsync(q => q.SetProperty(x => x.IsDeleted, true), ct);
        await _db.CommentLikes.Where(x => x.UserId == id)
            .ExecuteUpdateAsync(q => q.SetProperty(x => x.IsDeleted, true), ct);
        await _db.ChatMessages.Where(x => x.SenderId == id)
            .ExecuteUpdateAsync(q => q.SetProperty(x => x.IsDeleted, true)
                .SetProperty(x => x.Text, "").SetProperty(x => x.TextEn, (string?)null).SetProperty(x => x.MediaUrl, (string?)null), ct);
        await _db.ConversationMembers.Where(x => x.UserId == id)
            .ExecuteUpdateAsync(q => q.SetProperty(x => x.IsDeleted, true), ct);
        await _db.ChatReactions.Where(x => x.UserId == id)
            .ExecuteUpdateAsync(q => q.SetProperty(x => x.IsDeleted, true), ct);
        await _db.ChallengeSubmissions.Where(x => x.StudentId == id)
            .ExecuteUpdateAsync(q => q.SetProperty(x => x.IsDeleted, true)
                .SetProperty(x => x.Text, (string?)null).SetProperty(x => x.TextEn, (string?)null).SetProperty(x => x.MediaUrl, (string?)null), ct);

        // Uploaded media: remove stored files after metadata is persisted.
        var files = await _db.MediaAssets.Where(x => x.OwnerId == id).Select(x => x.StoredName).ToListAsync(ct);
        await _db.MediaAssets.Where(x => x.OwnerId == id)
            .ExecuteUpdateAsync(q => q.SetProperty(x => x.IsDeleted, true), ct);

        _db.AuditLogs.Add(new AuditLog
        {
            ActorId = id,
            Action = "account.self_delete",
            Entity = "User",
            EntityId = id.ToString(),
            Detail = "self-service deletion completed",
            At = now,
        });
        await _db.SaveChangesAsync(ct);
        _auth.Invalidate(id);

        if (files.Count > 0)
        {
            var root = Path.GetFullPath(_st.Path);
            foreach (var stored in files)
            {
                if (string.IsNullOrWhiteSpace(stored) || Path.GetFileName(stored) != stored) continue;
                try { File.Delete(Path.Combine(root, stored)); }
                catch (Exception ex) when (ex is IOException or UnauthorizedAccessException)
                {
                    _log.LogWarning(ex, "Could not remove media file {StoredName} during account deletion.", stored);
                }
            }
        }

        _log.LogInformation("Account {UserId} completed self-service deletion.", id);
        return NoContent();
    }
}
