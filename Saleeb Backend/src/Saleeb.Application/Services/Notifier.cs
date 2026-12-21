using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;
using Saleeb.Domain;

namespace Saleeb.Application.Services;

public sealed class Notifier : INotifier
{
    private readonly IAppDbContext _db; private readonly IServiceProvider _sp;
    public Notifier(IAppDbContext db, IServiceProvider sp) { _db = db; _sp = sp; }
    public async Task SendAsync(Guid userId, string title, string body, string type, CancellationToken ct = default, string? link = null, string? titleEn = null, string? bodyEn = null)
    {
        _db.Notifications.Add(new Notification { UserId = userId, Title = title, TitleEn = titleEn, Body = body, BodyEn = bodyEn, Type = type, Link = link });
        await _db.SaveChangesAsync(ct);
        var sender = _sp.GetService<IPushSender>();
        if (sender != null)
        {
            var tokens = await _db.DeviceTokens.Where(t => t.UserId == userId && t.Enabled).ToListAsync(ct);
            if (tokens.Count > 0) await sender.SendAsync(tokens, title, body, ct);
        }
    }
}

