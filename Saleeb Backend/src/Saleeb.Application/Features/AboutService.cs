using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using System.ComponentModel.DataAnnotations;
using System.Text.Json;

namespace Saleeb.Application.Features;

public interface IAboutService
{
    Task<List<AboutDto>> List(CancellationToken ct);
    Task<AboutDto> Upsert(AboutWrite w, CancellationToken ct);
    Task<ApiResult> Delete(Guid id, CancellationToken ct);
}

public sealed class AboutService : ServiceBase, IAboutService
{
    private readonly IAppDbContext _db;
 private readonly IAccessService _a;

    public AboutService(IAppDbContext db, IAccessService a) { _db = db; _a = a; }

    public Task<List<AboutDto>> List(CancellationToken ct) => _db.AboutEntries.OrderBy(x => x.Order).Select(x => new AboutDto(x.Id, x.Key, x.TitleAr, x.TitleEn, x.ValueAr, x.ValueEn, x.Order)).ToListAsync(ct);

    public async Task<AboutDto> Upsert(AboutWrite w, CancellationToken ct)
    {
        var e = await _db.AboutEntries.FirstOrDefaultAsync(x => x.Key == w.Key, ct);
        if (e == null) { e = new AboutEntry { Key = w.Key, CreatedBy = _a.UserId }; _db.AboutEntries.Add(e); }
        e.TitleAr = w.TitleAr ?? ""; e.TitleEn = w.TitleEn ?? ""; e.ValueAr = w.ValueAr ?? ""; e.ValueEn = w.ValueEn ?? ""; e.Order = w.Order; e.UpdatedBy = _a.UserId;
        await _db.SaveChangesAsync(ct); return new AboutDto(e.Id, e.Key, e.TitleAr, e.TitleEn, e.ValueAr, e.ValueEn, e.Order);
    }

    public async Task<ApiResult> Delete(Guid id, CancellationToken ct)
    {
        var e = await _db.AboutEntries.FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw ApiException.NotFound("Entry");
        e.IsDeleted = true; await _db.SaveChangesAsync(ct); return NoContent();
    }
}
