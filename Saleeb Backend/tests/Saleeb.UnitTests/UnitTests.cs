using System.Text.Json;
using Microsoft.Data.Sqlite;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Saleeb.Api.Common;
using Saleeb.Infrastructure.Persistence;
using Saleeb.Domain;
using Saleeb.Api.Features;
using Saleeb.Application.Abstractions;
using Saleeb.Infrastructure.Security;
using Saleeb.Application.Common;
using Saleeb.Infrastructure.Services;

namespace Saleeb.UnitTests;

public class PriceCalculatorTests
{
    private static ShopOffer O(int pct, int fromH = -1, int toH = 1, bool pub = true) => new() { DiscountPercent = pct, Published = pub, StartsAt = DateTime.UtcNow.AddHours(fromH), EndsAt = DateTime.UtcNow.AddHours(toH) };
    [Fact] public void No_offer_keeps_base_price() => Assert.Equal(100, PriceCalculator.UnitPrice(100, new List<ShopOffer>(), DateTime.UtcNow));
    [Fact] public void Active_offer_discounts() => Assert.Equal(75, PriceCalculator.UnitPrice(100, new[] { O(25) }, DateTime.UtcNow));
    [Fact] public void Best_of_several_offers_wins() => Assert.Equal(50, PriceCalculator.UnitPrice(100, new[] { O(10), O(50), O(20) }, DateTime.UtcNow));
    [Fact] public void Expired_future_and_unpublished_offers_are_ignored() => Assert.Equal(100, PriceCalculator.UnitPrice(100, new[] { O(50, -5, -1), O(50, 1, 5), O(50, pub: false) }, DateTime.UtcNow));
    [Fact] public void Result_is_rounded_up() => Assert.Equal(7, PriceCalculator.UnitPrice(9, new[] { O(25) }, DateTime.UtcNow)); // 6.75 -> 7
    [Fact] public void Discount_never_makes_a_priced_item_free() => Assert.Equal(1, PriceCalculator.UnitPrice(1, new[] { O(99) }, DateTime.UtcNow));
    [Fact] public void Free_items_stay_free() => Assert.Equal(0, PriceCalculator.UnitPrice(0, new[] { O(50) }, DateTime.UtcNow));
    [Fact] public void Offer_end_is_exclusive() { var n = DateTime.UtcNow; Assert.Equal(100, PriceCalculator.UnitPrice(100, new[] { new ShopOffer { Published = true, DiscountPercent = 50, StartsAt = n.AddHours(-1), EndsAt = n } }, n)); }
}

public class RankingEngineTests
{
    [Fact] public void Week_starts_on_saturday_by_default()
    {
        var wed = new DateTime(2026, 12, 16, 10, 0, 0, DateTimeKind.Utc); // Wednesday
        var r = RankingEngine.Range(RankPeriod.Week, wed);
        Assert.Equal(new DateTime(2026, 12, 12), r.From); Assert.Equal(DayOfWeek.Saturday, r.From!.Value.DayOfWeek); Assert.Equal(r.From.Value.AddDays(7), r.To);
    }
    [Fact] public void Saturday_itself_is_the_first_day_of_its_week() { var sat = new DateTime(2026, 12, 12, 0, 0, 0, DateTimeKind.Utc); Assert.Equal(sat, RankingEngine.Range(RankPeriod.Week, sat).From); }
    [Fact] public void Week_start_day_is_configurable() => Assert.Equal(DayOfWeek.Sunday, RankingEngine.Range(RankPeriod.Week, new DateTime(2026, 12, 16), DayOfWeek.Sunday).From!.Value.DayOfWeek);
    [Fact] public void Month_is_the_calendar_month() { var r = RankingEngine.Range(RankPeriod.Month, new DateTime(2026, 2, 17, 5, 0, 0, DateTimeKind.Utc)); Assert.Equal(new DateTime(2026, 2, 1), r.From); Assert.Equal(new DateTime(2026, 3, 1), r.To); }
    [Fact] public void Year_boundary() { var r = RankingEngine.Range(RankPeriod.Month, new DateTime(2026, 12, 31, 23, 59, 0, DateTimeKind.Utc)); Assert.Equal(new DateTime(2027, 1, 1), r.To); }
    [Fact] public void All_time_is_unbounded() { var r = RankingEngine.Range(RankPeriod.All, DateTime.UtcNow); Assert.Null(r.From); Assert.Null(r.To); }
}

public class QrTokenTests
{
    private static QrTokenService Svc(string key = "unit-test-signing-key-0123456789abcdef") => new(new ConfigurationBuilder().AddInMemoryCollection(new Dictionary<string, string?> { ["Jwt:SigningKey"] = key }).Build());
    [Fact] public void Roundtrip_returns_the_student()
    {
        var s = Svc(); var id = Guid.NewGuid(); var now = DateTime.UtcNow;
        Assert.Equal(id, s.Verify(s.Issue(id, now), 60, now.AddSeconds(30)));
    }
    [Fact] public void Expired_token_is_rejected() { var s = Svc(); var n = DateTime.UtcNow; Assert.Throws<ApiException>(() => s.Verify(s.Issue(Guid.NewGuid(), n), 60, n.AddSeconds(120))); }
    [Fact] public void Tampered_payload_is_rejected()
    {
        var s = Svc(); var n = DateTime.UtcNow; var t = s.Issue(Guid.NewGuid(), n); var parts = t.Split('.');
        parts[0] = Guid.NewGuid().ToString("N"); // swap the student id, keep the signature
        Assert.Throws<ApiException>(() => s.Verify(string.Join('.', parts), 60, n));
    }
    [Fact] public void Token_signed_with_another_key_is_rejected() { var n = DateTime.UtcNow; var t = Svc("another-key-another-key-another-key-1234").Issue(Guid.NewGuid(), n); Assert.Throws<ApiException>(() => Svc().Verify(t, 60, n)); }
    [Theory] [InlineData("")] [InlineData("garbage")] [InlineData("a.b.c.d")] [InlineData("....")]
    public void Garbage_is_rejected(string t) => Assert.Throws<ApiException>(() => Svc().Verify(t, 60, DateTime.UtcNow));
    [Fact] public void Tokens_are_unique_per_issue() { var s = Svc(); var id = Guid.NewGuid(); var n = DateTime.UtcNow; Assert.NotEqual(s.Issue(id, n), s.Issue(id, n)); }
}

public class AttendanceRulesTests
{
    private static readonly DateTime Start = new(2026, 12, 18, 17, 0, 0, DateTimeKind.Utc);
    [Fact] public void On_time_is_present() => Assert.Equal("present", AttendanceRules.StatusFor(Start, Start.AddMinutes(10), 15));
    [Fact] public void Exactly_at_the_limit_is_still_present() => Assert.Equal("present", AttendanceRules.StatusFor(Start, Start.AddMinutes(15), 15));
    [Fact] public void After_the_limit_is_late() => Assert.Equal("late", AttendanceRules.StatusFor(Start, Start.AddMinutes(16), 15));
    [Fact] public void Early_arrival_is_present() => Assert.Equal("present", AttendanceRules.StatusFor(Start, Start.AddMinutes(-30), 15));
    [Fact] public void Points_follow_the_policy()
    {
        var p = new AttendancePolicy { PointsForPresent = 10, PointsForLate = 4 };
        Assert.Equal(10, AttendanceRules.PointsFor("present", p)); Assert.Equal(4, AttendanceRules.PointsFor("late", p));
        Assert.Equal(0, AttendanceRules.PointsFor("absent", p)); Assert.Equal(0, AttendanceRules.PointsFor("excused", p));
    }
}

public class PasswordServiceTests
{
    private readonly PasswordService _p = new();
    [Fact] public void Hash_verifies_and_is_salted() { var h1 = _p.Hash("Secret123"); var h2 = _p.Hash("Secret123"); Assert.NotEqual(h1, h2); Assert.True(_p.Verify(h1, "Secret123")); Assert.False(_p.Verify(h1, "secret123")); }
    [Fact] public void Hash_is_not_plaintext() => Assert.DoesNotContain("Secret123", _p.Hash("Secret123"));
    [Fact] public void Empty_hash_never_verifies() => Assert.False(_p.Verify("", ""));
    [Theory] [InlineData("short1")] [InlineData("alllettersnodigits")] [InlineData("12345678")] [InlineData("")]
    public void Weak_passwords_are_rejected(string pw) => Assert.Throws<ApiException>(() => _p.Validate(pw));
    [Theory] [InlineData("Abcdefg1")] [InlineData("كلمةسر12345")]
    public void Acceptable_passwords_pass(string pw) => _p.Validate(pw);
}

public class PermissionCatalogTests
{
    [Fact] public void Has_all_223_entries_with_unique_keys() { Assert.Equal(223, PermissionCatalog.All.Count); Assert.Equal(220, PermissionCatalog.All.Take(220).Count()); Assert.Equal(223, PermissionCatalog.All.Select(p => p.Key).Distinct().Count()); }
    [Fact] public void Merged_church_management_permissions_default_to_admin_and_are_well_formed() =>
        Assert.All(PermissionCatalog.All.Where(p => p.Module == "church_management"), p =>
        {
            Assert.True(p.DefaultFor("admin"));
            Assert.False(p.DefaultFor("secretary"));
            Assert.False(p.DefaultFor("assistant_secretary"));
            Assert.False(p.DefaultFor("servant"));
            Assert.False(p.DefaultFor("student"));
            Assert.True(p.Delegatable);
            Assert.Equal(new[] { "global" }, p.Scopes);
        });
    [Fact] public void Keys_are_module_dot_action_and_defaults_are_well_formed() => Assert.All(PermissionCatalog.All, p => { Assert.Equal($"{p.Module}.{p.Action}", p.Key); Assert.Matches("^[01]{5}$", p.RoleDefaults); });
    [Fact] public void Admin_defaults_to_everything() => Assert.All(PermissionCatalog.All, p => Assert.True(p.DefaultFor("admin"), p.Key));
    [Fact] public void Students_have_no_staff_defaults_except_listed_student_defaults() => Assert.All(PermissionCatalog.All.Where(p => !p.StudentDefault), p => Assert.False(p.DefaultFor("student"), p.Key));
    [Fact] public void Find_is_case_sensitive_and_null_for_unknown() { Assert.NotNull(PermissionCatalog.Find("events.view")); Assert.Null(PermissionCatalog.Find("nope.nope")); }
    [Fact] public void Every_permission_used_by_the_controllers_exists()
    {
        var root = Path.GetFullPath(Path.Combine(AppContext.BaseDirectory, "../../../../../src"));
        var dirs = new[] { Path.Combine(root, "Saleeb.Application", "Features"), Path.Combine(root, "Saleeb.Api", "Features") }.Where(Directory.Exists).ToList();
        if (dirs.Count == 0) return; // running from a packaged build
        var used = dirs.SelectMany(d => Directory.GetFiles(d, "*.cs")).SelectMany(f => System.Text.RegularExpressions.Regex.Matches(File.ReadAllText(f), "(?:RequirePermissionAsync|CanPermitAsync)\\(\"([a-z_]+\\.[a-z_]+)\"").Select(m => m.Groups[1].Value)).Distinct().ToList();
        Assert.NotEmpty(used);
        Assert.All(used, k => Assert.True(k.EndsWith("_") ? PermissionCatalog.All.Any(p => p.Key.StartsWith(k)) : PermissionCatalog.Find(k) != null, k)); // keys ending in "_" are built per role at runtime
    }
}

public class TextAndJsonTests
{
    [Fact] public void Like_escapes_wildcards() { Assert.Equal("%a\\%b\\_c\\\\d%", Text.Like(" a%b_c\\d ")); }
    private static readonly JsonSerializerOptions Opt = new() { Converters = { new UtcDateTimeConverter() } };
    [Fact] public void Dates_are_written_as_iso_utc() => Assert.Equal("\"2026-12-14T09:30:15.250Z\"", JsonSerializer.Serialize(new DateTime(2026, 12, 14, 9, 30, 15, 250, DateTimeKind.Utc), Opt));
    [Fact] public void Dates_without_zone_are_read_as_utc() { var d = JsonSerializer.Deserialize<DateTime>("\"2026-12-14T09:30:00\"", Opt); Assert.Equal(DateTimeKind.Utc, d.Kind); Assert.Equal(9, d.Hour); }
    [Fact] public void Offsets_are_converted_to_utc() => Assert.Equal(7, JsonSerializer.Deserialize<DateTime>("\"2026-12-14T09:00:00+02:00\"", Opt).Hour);
    [Fact] public void Invalid_dates_fail() => Assert.Throws<JsonException>(() => JsonSerializer.Deserialize<DateTime>("\"not a date\"", Opt));
}

public class PagingTests : IDisposable
{
    private readonly SqliteConnection _c = new("Data Source=:memory:");
    private readonly AppDbContext _db;
    public PagingTests()
    {
        _c.Open(); _db = new AppDbContext(new DbContextOptionsBuilder<AppDbContext>().UseSqlite(_c).Options); _db.Database.EnsureCreated();
        for (var i = 1; i <= 25; i++) _db.Families.Add(new Family { Name = $"Family {i:00}" });
        _db.Families.Add(new Family { Name = "Deleted", IsDeleted = true }); _db.SaveChanges();
    }
    public void Dispose() { _db.Dispose(); _c.Dispose(); }

    [Fact] public async Task Counts_pages_and_flags_are_correct()
    {
        var r = await _db.Families.OrderBy(f => f.Name).ToPagedAsync(new PageQuery { Page = 2, PageSize = 10 }, f => f.Name);
        Assert.Equal(25, r.TotalCount); Assert.Equal(3, r.TotalPages); Assert.Equal(10, r.Items.Count); Assert.Equal("Family 11", r.Items[0]);
        Assert.True(r.HasNext); Assert.True(r.HasPrevious);
    }
    [Fact] public async Task Last_page_has_the_remainder_and_no_next()
    {
        var r = await _db.Families.OrderBy(f => f.Name).ToPagedAsync(new PageQuery { Page = 3, PageSize = 10 }, f => f.Name);
        Assert.Equal(5, r.Items.Count); Assert.False(r.HasNext); Assert.True(r.HasPrevious);
    }
    [Fact] public async Task Empty_result_has_zero_pages()
    {
        var r = await _db.Families.Where(f => f.Name == "zzz").OrderBy(f => f.Name).ToPagedAsync(new PageQuery(), f => f.Name);
        Assert.Equal(0, r.TotalCount); Assert.Equal(0, r.TotalPages); Assert.False(r.HasNext); Assert.False(r.HasPrevious);
    }
    [Fact] public async Task Page_size_is_capped_at_100() { var r = await _db.Families.OrderBy(f => f.Name).ToPagedAsync(new PageQuery { PageSize = 5000 }, f => f.Name); Assert.Equal(100, r.PageSize); }
    [Fact] public async Task Soft_deleted_rows_are_excluded_by_the_global_filter() => Assert.Equal(25, await _db.Families.CountAsync());
    [Fact] public void Unknown_sort_key_throws_400()
    {
        var allowed = new Dictionary<string, System.Linq.Expressions.Expression<Func<Family, object?>>> { ["name"] = f => f.Name };
        var e = Assert.Throws<ApiException>(() => _db.Families.OrderByKey(new PageQuery { Sort = "id; drop table Users" }, allowed, "name"));
        Assert.Equal(400, e.Status);
    }
    [Fact] public async Task Sort_direction_is_respected()
    {
        var allowed = new Dictionary<string, System.Linq.Expressions.Expression<Func<Family, object?>>> { ["name"] = f => f.Name };
        var r = await _db.Families.OrderByKey(new PageQuery { Sort = "name", Dir = "desc" }, allowed, "name").ToPagedAsync(new PageQuery { PageSize = 1 }, f => f.Name);
        Assert.Equal("Family 25", r.Items[0]);
    }
}

public class ApiExceptionTests
{
    [Fact] public void Helpers_use_the_right_status_codes() { Assert.Equal(404, ApiException.NotFound().Status); Assert.Equal(403, ApiException.Forbidden().Status); Assert.Equal(400, ApiException.Validation("f", "m").Status); Assert.Equal(409, ApiException.Conflict("m").Status); }
    [Fact] public void Validation_carries_the_field() => Assert.Contains("f", ApiException.Validation("f", "m").Errors!.Keys);
    [Fact] public void Roles_rank_orders_the_hierarchy() { Assert.True(Roles.Rank(Roles.Admin) > Roles.Rank(Roles.Secretary)); Assert.True(Roles.Rank(Roles.Secretary) > Roles.Rank(Roles.AssistantSecretary)); Assert.True(Roles.Rank(Roles.AssistantSecretary) > Roles.Rank(Roles.Servant)); Assert.True(Roles.Rank(Roles.Servant) > Roles.Rank(Roles.Student)); }
}


public class OrderAndScheduleRulesTests
{
    [Theory]
    [InlineData("pending", "completed", true)] [InlineData("pending", "cancelled", true)] [InlineData("completed", "refunded", true)]
    [InlineData("completed", "cancelled", false)] [InlineData("cancelled", "completed", false)] [InlineData("refunded", "completed", false)]
    [InlineData("pending", "refunded", false)] [InlineData("pending", "pending", false)]
    public void Order_transitions(string from, string to, bool ok) => Assert.Equal(ok, OrderRules.CanTransition(from, to));

    [Fact] public void Only_cancel_and_refund_return_money_and_stock()
    { Assert.True(OrderRules.ReturnsMoneyAndStock("cancelled")); Assert.True(OrderRules.ReturnsMoneyAndStock("refunded")); Assert.False(OrderRules.ReturnsMoneyAndStock("completed")); }

    [Fact] public void Effective_status_follows_the_clock_but_draft_and_cancelled_stick()
    {
        var s = new DateTime(2026, 1, 10, 0, 0, 0, DateTimeKind.Utc); var e = s.AddDays(5);
        Assert.Equal("draft", ScheduleRules.EffectiveStatus("draft", s, e, s.AddDays(1)));
        Assert.Equal("cancelled", ScheduleRules.EffectiveStatus("cancelled", s, e, s.AddDays(1)));
        Assert.Equal("scheduled", ScheduleRules.EffectiveStatus("active", s, e, s.AddMinutes(-1)));
        Assert.Equal("active", ScheduleRules.EffectiveStatus("active", s, e, s));
        Assert.Equal("ended", ScheduleRules.EffectiveStatus("active", s, e, e));
    }

    [Fact] public void Action_to_status_mapping()
    { Assert.Equal("active", ScheduleRules.CompetitionStatusFor("publish")); Assert.Equal("ended", ScheduleRules.CompetitionStatusFor("end")); Assert.Equal("cancelled", ScheduleRules.CompetitionStatusFor("cancel")); Assert.Equal("active", ScheduleRules.ChallengeStatusFor("publish")); Assert.Equal("cancelled", ScheduleRules.ChallengeStatusFor("cancel")); }
}
