using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;

namespace Saleeb.Application.Features;

public interface INotificationsService
{
    Task<PagedResult<NotificationDto>> List(PageQuery p, bool? unread, CancellationToken ct);
    Task<UnreadDto> Unread(CancellationToken ct);
    Task<ApiResult> Read(Guid id, CancellationToken ct);
    Task<ApiResult> ReadAll(CancellationToken ct);
    Task<ApiResult> Delete(Guid id, CancellationToken ct);
    Task<ApiResult> RegisterToken(DeviceTokenWrite w, CancellationToken ct);
    Task<ApiResult> RemoveToken(string token, CancellationToken ct);
}

public sealed class NotificationsService : ServiceBase, INotificationsService
{
    private readonly IAppDbContext _db;
 private readonly IAccessService _a;

    public NotificationsService(IAppDbContext db, IAccessService a) { _db = db; _a = a; }

    public async Task<PagedResult<NotificationDto>> List(PageQuery p, bool? unread, CancellationToken ct)
    {
        var me = _a.UserId; var q = _db.Notifications.AsNoTracking().Where(n => n.UserId == me);
        if (unread == true) q = q.Where(n => n.ReadAt == null);
        return await q.OrderByDescending(n => n.CreatedAt).ToPagedAsync(p, n => new NotificationDto(n.Id, n.Title, n.Body, n.Type, n.Link, n.ReadAt != null, n.CreatedAt, n.TitleEn, n.BodyEn), ct);
    }

    public async Task<UnreadDto> Unread(CancellationToken ct) { var me = _a.UserId; return new UnreadDto(await _db.Notifications.CountAsync(n => n.UserId == me && n.ReadAt == null, ct)); }

    public async Task<ApiResult> Read(Guid id, CancellationToken ct)
    {
        var me = _a.UserId; var now = DateTime.UtcNow;
        var rows = await _db.Notifications.Where(n => n.Id == id && n.UserId == me).ExecuteUpdateAsync(u => u.SetProperty(n => n.ReadAt, n => n.ReadAt ?? now), ct);
        return rows == 0 ? throw ApiException.NotFound("Notification") : NoContent();
    }

    public async Task<ApiResult> ReadAll(CancellationToken ct) { var me = _a.UserId; var now = DateTime.UtcNow; await _db.Notifications.Where(n => n.UserId == me && n.ReadAt == null).ExecuteUpdateAsync(u => u.SetProperty(n => n.ReadAt, now), ct); return NoContent(); }

    public async Task<ApiResult> Delete(Guid id, CancellationToken ct)
    {
        var me = _a.UserId; var n = await _db.Notifications.FirstOrDefaultAsync(x => x.Id == id && x.UserId == me, ct) ?? throw ApiException.NotFound("Notification");
        n.IsDeleted = true; await _db.SaveChangesAsync(ct); return NoContent();
    }

    public async Task<ApiResult> RegisterToken(DeviceTokenWrite w, CancellationToken ct)
    {
        if (w.Platform is not ("android" or "ios" or "web")) throw ApiException.Validation("platform", "Platform must be android, ios or web.");
        var me = _a.UserId;
        // Include soft-deleted rows so a returning installation reactivates its
        // existing record instead of accumulating one row per login cycle.
        var t = await _db.DeviceTokens.IgnoreQueryFilters().FirstOrDefaultAsync(x => x.Token == w.Token, ct);
        if (t == null) _db.DeviceTokens.Add(new DeviceToken { UserId = me, Token = w.Token, Platform = w.Platform, CreatedBy = me });
        else { t.UserId = me; t.Platform = w.Platform; t.Enabled = true; t.IsDeleted = false; t.LastSeenAt = DateTime.UtcNow; }
        try { await _db.SaveChangesAsync(ct); } catch (DbUpdateException) { /* concurrent insert of the same token: already registered */ }
        return NoContent();
    }

    public async Task<ApiResult> RemoveToken(string token, CancellationToken ct)
    {
        var me = _a.UserId; var t = await _db.DeviceTokens.FirstOrDefaultAsync(x => x.Token == token && x.UserId == me, ct);
        if (t != null) { t.IsDeleted = true; await _db.SaveChangesAsync(ct); }
        return NoContent();
    }
}
