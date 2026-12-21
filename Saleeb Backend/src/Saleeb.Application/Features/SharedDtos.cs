using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;

namespace Saleeb.Application.Features;


/// <summary>Matches the Flutter `AppUser` model one-to-one (gradeId = stage id, classId = group id).</summary>
public sealed record AppUserDto(Guid Id, string Role, string FullName, string DisplayName, string Phone, string? Email, string? AccountId, bool MustChangePassword, string? Avatar, Guid? GradeId, Guid? ClassId, Guid? FamilyId, string? ChurchId, List<Guid> ClassIds, string? NationalId = null, string? QrPayload = null, DateTime? QrIssuedAt = null, DateTime? QrExpiresAt = null);


public static class UserMapper
{
    public static async Task<AppUserDto> ToDtoAsync(IAppDbContext db, User u, CancellationToken ct = default, IQrTokenService? qr = null)
    {
        var now = DateTime.UtcNow;
        var fams = await db.FamilyMembers.Where(f => f.UserId == u.Id).OrderBy(f => f.CreatedAt).Select(f => f.FamilyId).ToListAsync(ct);
        var groups = await db.GroupAssignments.Where(a => a.UserId == u.Id && (a.To == null || a.To > now)).Select(a => a.GroupId).ToListAsync(ct);
        Guid? stage = null;
        if (groups.Count > 0) stage = await db.Groups.Where(g => g.Id == groups[0]).Select(g => (Guid?)g.StageId).FirstOrDefaultAsync(ct);
        string? qrPayload = null; DateTime? qrIssuedAt = null; DateTime? qrExpiresAt = null;
        if (qr != null)
        {
            qrIssuedAt = now;
            qrExpiresAt = now.AddSeconds(AuthService.UserQrValiditySeconds);
            qrPayload = qr.Issue(u.Id, now);
        }
        return new AppUserDto(u.Id, u.Role, u.FullName, u.DisplayName ?? u.FullName, u.Phone ?? "", u.Email, u.Username ?? u.LegacyCode, u.MustChangePassword, u.Avatar, stage, groups.Count > 0 ? groups[0] : null, fams.Count > 0 ? fams[0] : null, null, groups, u.NationalId, qrPayload, qrIssuedAt, qrExpiresAt);
    }
}


public sealed record IdName(Guid Id, string Name);

public sealed record MessageDto(string Message);

public sealed record CreatedDto(Guid Id);


public static class Text
{
    /// <summary>Escapes LIKE wildcards so a search keyword is always treated literally.</summary>
    public static string Like(string q) => "%" + q.Trim().Replace("\\", "\\\\").Replace("%", "\\%").Replace("_", "\\_") + "%";
}
