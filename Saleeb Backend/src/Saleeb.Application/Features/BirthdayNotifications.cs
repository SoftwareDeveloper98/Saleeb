using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Modules.Notifications;

namespace Saleeb.Application.Features;

/// <summary>Creates the in-app birthday greeting for each active account, at most once per Cairo calendar day.</summary>
public sealed class BirthdayNotificationDispatcher
{
    private static readonly SemaphoreSlim DispatchGate = new(1, 1);
    private static readonly TimeZoneInfo Cairo = FindCairoTimeZone();
    private readonly INotificationsDbContext _db;
    private readonly IClock _clock;
    private readonly INotifier _notifier;
    private readonly ILogger<BirthdayNotificationDispatcher> _log;

    public BirthdayNotificationDispatcher(
        INotificationsDbContext db,
        IClock clock,
        INotifier notifier,
        ILogger<BirthdayNotificationDispatcher> log)
    {
        _db = db;
        _clock = clock;
        _notifier = notifier;
        _log = log;
    }

    public async Task<int> DispatchTodayAsync(CancellationToken ct)
    {
        await DispatchGate.WaitAsync(ct);
        try { return await DispatchTodayLockedAsync(ct); }
        finally { DispatchGate.Release(); }
    }

    private async Task<int> DispatchTodayLockedAsync(CancellationToken ct)
    {
        var nowUtc = DateTime.SpecifyKind(_clock.UtcNow, DateTimeKind.Utc);
        var localToday = DateOnly.FromDateTime(TimeZoneInfo.ConvertTimeFromUtc(nowUtc, Cairo));
        var startUtc = CairoDayStartUtc(localToday);
        var endUtc = CairoDayStartUtc(localToday.AddDays(1));
        var isLeapDayObservedToday = localToday.Month == 2 && localToday.Day == 28 && !DateTime.IsLeapYear(localToday.Year);

        var birthdays = await _db.Users
            .Where(user => user.Status == "active" && user.BirthDate != null &&
                user.BirthDate.Value.Month == localToday.Month &&
                (user.BirthDate.Value.Day == localToday.Day ||
                    (isLeapDayObservedToday && user.BirthDate.Value.Month == 2 && user.BirthDate.Value.Day == 29)))
            .Select(user => new
            {
                user.Id,
                Name = user.DisplayName ?? user.FullName,
            })
            .ToListAsync(ct);
        if (birthdays.Count == 0) return 0;

        // Inspect soft-deleted rows too, so removing a birthday greeting from the
        // inbox cannot cause the scheduler to recreate it every polling interval.
        var alreadySent = (await _db.Notifications
                .IgnoreQueryFilters()
                .Where(notification => notification.Type == "birthday" &&
                    notification.CreatedAt >= startUtc && notification.CreatedAt < endUtc)
                .Select(notification => notification.UserId)
                .ToListAsync(ct))
            .ToHashSet();

        var created = 0;
        foreach (var birthday in birthdays)
        {
            ct.ThrowIfCancellationRequested();
            if (alreadySent.Contains(birthday.Id)) continue;

            var name = string.IsNullOrWhiteSpace(birthday.Name) ? null : birthday.Name.Trim();
            if (name is { Length: > 150 }) name = name[..150];
            var titleAr = name is null ? "عيد ميلاد سعيد!" : $"عيد ميلاد سعيد يا {name}!";
            var titleEn = name is null ? "Happy birthday!" : $"Happy birthday, {name}!";
            try
            {
                await _notifier.SendAsync(
                    birthday.Id,
                    titleAr,
                    "نتمنى لك يومًا جميلًا وعامًا مليئًا بالفرح والبركة.",
                    "birthday",
                    ct,
                    titleEn: titleEn,
                    bodyEn: "Wishing you a joyful and blessed year ahead.");
                alreadySent.Add(birthday.Id);
                created++;
            }
            catch (OperationCanceledException) when (ct.IsCancellationRequested)
            {
                throw;
            }
            catch (Exception ex)
            {
                // Log no user name or birth date; the next scheduled pass retries failures.
                _log.LogError("Could not create a birthday notification ({ErrorType})", ex.GetType().Name);
            }
        }

        return created;
    }

    private static DateTime CairoDayStartUtc(DateOnly day)
    {
        var localMidnight = new DateTime(day.Year, day.Month, day.Day, 0, 0, 0, DateTimeKind.Unspecified);
        // A daylight-saving transition can make midnight invalid or ambiguous.
        // Advance to the first valid local instant; for ambiguity choose the
        // larger UTC offset, which is the earlier occurrence of that midnight.
        while (Cairo.IsInvalidTime(localMidnight)) localMidnight = localMidnight.AddMinutes(1);
        if (Cairo.IsAmbiguousTime(localMidnight))
        {
            var firstOffset = Cairo.GetAmbiguousTimeOffsets(localMidnight).Max();
            return new DateTimeOffset(localMidnight, firstOffset).UtcDateTime;
        }
        return TimeZoneInfo.ConvertTimeToUtc(localMidnight, Cairo);
    }

    private static TimeZoneInfo FindCairoTimeZone()
    {
        try { return TimeZoneInfo.FindSystemTimeZoneById("Africa/Cairo"); }
        catch (TimeZoneNotFoundException)
        {
            try { return TimeZoneInfo.FindSystemTimeZoneById("Egypt Standard Time"); }
            catch (TimeZoneNotFoundException) { return TimeZoneInfo.CreateCustomTimeZone("Cairo", TimeSpan.FromHours(2), "Cairo", "Cairo"); }
        }
    }
}
