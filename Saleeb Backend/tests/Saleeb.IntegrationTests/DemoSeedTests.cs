using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Saleeb.Infrastructure.Persistence;

namespace Saleeb.IntegrationTests;

/// <summary>
/// Boots the real API on a dedicated SQL Server database with Seed:DemoData=true and checks that the demo data set
/// feeds every API added for the parity work (RBAC workspace/custom roles, gamification config/extras/cross-family,
/// reel metadata, legacy engagement).
/// </summary>
[Collection("api")]
public class DemoSeedTests
{
    private readonly TestApp _t;
    public DemoSeedTests(TestApp t) => _t = t;

    private static async Task<HttpClient> LoginAsync(WebApplicationFactory<Program> factory, string identifier, string password)
    {
        string nationalId;
        using (var scope = factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
            nationalId = db.Users.AsNoTracking().Where(u => u.LegacyCode == identifier || u.Phone == identifier).Select(u => u.NationalId!).First();
        }
        var c = factory.CreateClient();
        var r = await c.PostAsJsonAsync("/api/v1/auth/login", new { nationalId, password });
        r.EnsureSuccessStatusCode();
        var j = await r.Content.ReadFromJsonAsync<JsonElement>();
        c.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", j.GetProperty("accessToken").GetString());
        return c;
    }

    [Fact]
    public async Task Demo_seed_feeds_new_apis()
    {
        using var database = new SqlServerTestDatabase();
        var storage = Path.Combine(Path.GetTempPath(), $"saleeb-demo-storage-{Guid.NewGuid():N}");
        // Configuration is read while Program.cs top-level statements run, so the isolated database and seed flags are
        // supplied as environment variables (the collection runs sequentially); the original values are restored below.
        var overrides = new Dictionary<string, string?>
        {
            ["ConnectionStrings__Default"] = database.ConnectionString,
            ["Seed__DemoData"] = "true",
            ["Seed__DemoPassword"] = TestApp.Pw,
            ["Storage__Path"] = storage,
            ["RateLimit__AuthPerMinute"] = "100000",
            ["RateLimit__WritePerMinute"] = "100000",
        };
        var previous = overrides.Keys.ToDictionary(k => k, Environment.GetEnvironmentVariable);
        foreach (var kv in overrides) Environment.SetEnvironmentVariable(kv.Key, kv.Value);
        try
        {
            using var factory = new WebApplicationFactory<Program>();
            var admin = await LoginAsync(factory, "01000000000", TestApp.Pw);
            var student = await LoginAsync(factory, "STU-0001", TestApp.Pw);

            Guid fam1, fam2, fam3, stu1, servantLeader, contentEditor;
            using (var scope = factory.Services.CreateScope())
            {
                var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
                stu1 = db.Users.AsNoTracking().Single(u => u.LegacyCode == "STU-0001").Id;
                servantLeader = db.Users.AsNoTracking().Single(u => u.LegacyCode == "SVT-1003").Id;
                contentEditor = db.Users.AsNoTracking().Single(u => u.LegacyCode == "AST-1002").Id;
                fam1 = db.FamilyMembers.Where(m => m.UserId == stu1).Select(m => m.FamilyId).First();
                var fam2User = db.Users.AsNoTracking().Single(u => u.LegacyCode == "STU-0012").Id;
                fam2 = db.FamilyMembers.Where(m => m.UserId == fam2User).Select(m => m.FamilyId).First();
                fam3 = db.Families.Where(f => f.Id != fam1 && f.Id != fam2).Select(f => f.Id).First();
                var nationalIds = db.Users.AsNoTracking().Select(u => u.NationalId).ToList();
                Assert.All(nationalIds, nid => Assert.Matches(@"^\d{14}$", nid!));
                Assert.Equal(nationalIds.Count, nationalIds.Distinct().Count());
                Assert.Contains(db.PostComments.AsNoTracking(), comment => comment.TextAr != null && comment.TextEn != null);
                Assert.Contains(db.ChallengeSubmissions.AsNoTracking(), submission => submission.Text != null && submission.TextEn != null);
            }

            // ---- RBAC workspace + custom roles
            var rolesResp = await admin.GetAsync("/api/v1/permissions/custom-roles");
            Assert.Equal(HttpStatusCode.OK, rolesResp.StatusCode);
            var roles = await rolesResp.J();
            Assert.Equal(2, roles.GetProperty("roles").GetArrayLength());
            Assert.Contains(roles.GetProperty("roles").EnumerateArray(), r => r.GetProperty("id").GetString() == "role-group-leader" && r.GetProperty("scopes").GetProperty("manageCompetitions").GetString() == "classes");
            var assignments = roles.GetProperty("assignments");
            Assert.Equal("role-group-leader", assignments.GetProperty(servantLeader.ToString()).GetString());
            Assert.Equal("role-content-editor", assignments.GetProperty(contentEditor.ToString()).GetString());

            var wsResp = await admin.GetAsync("/api/v1/permissions/workspace");
            Assert.Equal(HttpStatusCode.OK, wsResp.StatusCode);
            var ws = await wsResp.J();
            Assert.True(ws.GetProperty("templatesSeeded").GetBoolean());
            Assert.Equal(4, ws.GetProperty("templates").GetArrayLength());
            Assert.True(ws.GetProperty("policies").GetProperty(fam1.ToString()).GetProperty("studentPermissionsEnabled").GetBoolean());
            Assert.Equal(2, ws.GetProperty("audit").GetArrayLength());

            // ---- Gamification config (servantMaxPoints etc.)
            async Task<JsonElement> Config(Guid fam)
            {
                var r = await admin.GetAsync($"/api/v1/families/{fam}/gamification/config");
                Assert.Equal(HttpStatusCode.OK, r.StatusCode);
                return await r.J();
            }
            var cfg1 = await Config(fam1);
            Assert.True(cfg1.GetProperty("enabled").GetBoolean());
            Assert.Equal(6, cfg1.GetProperty("weekStartDay").GetInt32());
            Assert.True(cfg1.GetProperty("allowResubmit").GetBoolean());
            Assert.Equal(300, cfg1.GetProperty("servantMaxPoints").GetInt32());
            Assert.False(cfg1.GetProperty("shopMapping").GetBoolean());
            Assert.Equal(24, cfg1.GetProperty("reminderHours").GetInt32());
            var cfg2 = await Config(fam2);
            Assert.Equal(7, cfg2.GetProperty("weekStartDay").GetInt32());
            Assert.False(cfg2.GetProperty("allowResubmit").GetBoolean());
            Assert.Equal(150, cfg2.GetProperty("servantMaxPoints").GetInt32());
            Assert.True(cfg2.GetProperty("shopMapping").GetBoolean());
            Assert.Equal(12, cfg2.GetProperty("reminderHours").GetInt32());
            var cfg3 = await Config(fam3);
            Assert.False(cfg3.GetProperty("enabled").GetBoolean());
            Assert.Equal(300, cfg3.GetProperty("servantMaxPoints").GetInt32());

            // ---- Competition extras, group scope and result publication
            var compsResp = await admin.GetAsync($"/api/v1/families/{fam1}/gamification/competitions?pageSize=100");
            Assert.Equal(HttpStatusCode.OK, compsResp.StatusCode);
            var comps = (await compsResp.J()).GetProperty("items").EnumerateArray().ToList();
            JsonElement Comp(string titleEn) => comps.Single(c => c.GetProperty("extra").GetProperty("titleEn").GetString() == titleEn);

            var c1 = Comp("Nativity Fast competition");
            var ex1 = c1.GetProperty("extra");
            Assert.Equal(3, ex1.GetProperty("prizePoints").GetArrayLength());
            Assert.Equal(200, ex1.GetProperty("prizePoints")[0].GetInt32());
            Assert.Equal(4, ex1.GetProperty("milestones").GetArrayLength());
            Assert.Equal("linked", ex1.GetProperty("scoring").GetString());
            Assert.False(string.IsNullOrWhiteSpace(ex1.GetProperty("achievementId").GetString()));

            var groupsComp = Comp("Second-year groups challenge");
            Assert.Equal("groups", groupsComp.GetProperty("scope").GetString());
            Assert.Equal(JsonValueKind.Null, groupsComp.GetProperty("groupId").ValueKind);
            Assert.Equal(2, groupsComp.GetProperty("groupIds").GetArrayLength());

            var endedComp = Comp("November competition");
            Assert.Equal("ended", endedComp.GetProperty("status").GetString());
            Assert.Equal(JsonValueKind.String, endedComp.GetProperty("resultsPublishedAt").ValueKind);

            // ---- Cross-family demo competition
            var crossResp = await admin.GetAsync("/api/v1/gamification/cross-family-competitions?pageSize=100");
            Assert.Equal(HttpStatusCode.OK, crossResp.StatusCode);
            var cross = (await crossResp.J()).GetProperty("items").EnumerateArray().Single(c => c.GetProperty("extra").GetProperty("titleEn").GetString() == "Great family challenge");
            Assert.Equal("crossFamily", cross.GetProperty("scope").GetString());
            Assert.Equal(2, cross.GetProperty("familyIds").GetArrayLength());
            Assert.Equal(JsonValueKind.Null, cross.GetProperty("extra").GetProperty("achievementId").ValueKind);
            var crossId = cross.GetProperty("id").GetString();
            Assert.Contains(comps, c => c.GetProperty("id").GetString() == crossId);   // also listed in the host family's list
            var joinCross = await student.PostAsync($"/api/v1/gamification/cross-family-competitions/{crossId}/join", null);
            Assert.Equal(HttpStatusCode.NoContent, joinCross.StatusCode);
            var board = await admin.GetAsync($"/api/v1/gamification/cross-family-competitions/{crossId}/board");
            Assert.Equal(HttpStatusCode.OK, board.StatusCode);

            // ---- Challenge extras and audience
            var chalResp = await admin.GetAsync($"/api/v1/families/{fam1}/gamification/challenges?pageSize=100");
            Assert.Equal(HttpStatusCode.OK, chalResp.StatusCode);
            var chals = (await chalResp.J()).GetProperty("items").EnumerateArray().ToList();
            var chHelp = chals.Single(c => c.GetProperty("extra").GetProperty("titleEn").GetString() == "Help someone today");
            Assert.Equal("both", chHelp.GetProperty("extra").GetProperty("evidence").GetString());
            Assert.False(string.IsNullOrWhiteSpace(chHelp.GetProperty("extra").GetProperty("requirementsEn").GetString()));
            var chMass = chals.Single(c => c.GetProperty("extra").GetProperty("titleEn").GetString() == "Attend Friday Mass");
            Assert.Equal(1, chMass.GetProperty("groupIds").GetArrayLength());

            var stuChals = await (await student.GetAsync($"/api/v1/families/{fam1}/gamification/challenges?pageSize=100")).J();
            var stuTitles = stuChals.GetProperty("items").EnumerateArray().Select(c => c.GetProperty("extra").GetProperty("titleEn").GetString()).ToList();
            Assert.Contains("Attend Friday Mass", stuTitles);
            Assert.Contains("Gospel reading challenge", stuTitles);
            Assert.Contains("Help someone today", stuTitles);
            Assert.DoesNotContain("Memorize the weekly verse", stuTitles);   // other group

            // ---- Reel metadata on a seeded video post
            var feed = await (await admin.GetAsync($"/api/v1/families/{fam1}/community/posts?pageSize=100")).J();
            var videos = feed.GetProperty("items").EnumerateArray().Where(p => p.GetProperty("kind").GetString() == "video").ToList();
            Assert.Equal(6, videos.Count);   // FP-RL-01 + five family-1 demo reels
            Assert.All(videos, video =>
            {
                Assert.False(string.IsNullOrWhiteSpace(video.GetProperty("mediaUrl").GetString()));
                Assert.False(string.IsNullOrWhiteSpace(video.GetProperty("text").GetString()));
            });
            var studentFeed = await (await student.GetAsync($"/api/v1/families/{fam1}/community/posts?kind=video&pageSize=100")).J();
            var studentVideos = studentFeed.GetProperty("items").EnumerateArray()
                .Where(post => post.GetProperty("kind").GetString() == "video").ToList();
            Assert.Equal(6, studentVideos.Count);

            // Students get a broad, family-scoped, preset-only comment picker.
            var reelId = studentVideos.First().GetProperty("id").GetGuid();
            var choices = await (await student.GetAsync(
                $"/api/v1/families/{fam1}/community/interaction/reel/{reelId}/comment-choices")).J();
            Assert.True(choices.EnumerateArray()
                .Sum(category => category.GetProperty("comments").GetArrayLength()) >= 50);
            var reel = videos.Single(p => p.GetProperty("text").GetString()!.StartsWith("تلاوة"));
            Assert.Equal(48, reel.GetProperty("durationSeconds").GetInt32());
            Assert.Equal("assets/images/saleeb/reel_thumb.jpg", reel.GetProperty("thumbnailUrl").GetString());
            Assert.Equal("https://flutter.github.io/assets-for-api-docs/assets/videos/butterfly.mp4", reel.GetProperty("mediaUrl").GetString());
            Assert.Equal("secretary", reel.GetProperty("authorRole").GetString());

            // ---- Legacy engagement: achievements, challenges, join/complete, ended challenge
            var ach = await (await student.GetAsync("/api/v1/engagement/achievements")).J();
            Assert.Equal(6, ach.GetArrayLength());
            Assert.True(ach.EnumerateArray().All(a => a.GetProperty("stafro").GetInt32() == 0));

            var legacy = await (await student.GetAsync("/api/v1/engagement/challenges")).J();
            var legacyRows = legacy.EnumerateArray().ToList();
            Assert.Equal(5, legacyRows.Count);
            var chJoin = legacyRows.Single(r => r.GetProperty("rewardStafro").GetInt32() == 200);
            Assert.True(chJoin.GetProperty("joined").GetBoolean());    // seeded progress
            Assert.False(chJoin.GetProperty("completed").GetBoolean());
            Assert.DoesNotContain(legacyRows, r => r.GetProperty("rewardStafro").GetInt32() == 80);   // other group
            var chRead = legacyRows.Single(r => r.GetProperty("rewardStafro").GetInt32() == 150);
            Assert.False(chRead.GetProperty("joined").GetBoolean());
            var chReadId = chRead.GetProperty("id").GetString();

            var join = await student.PostAsync($"/api/v1/engagement/challenges/{chReadId}/join", null);
            Assert.Equal(HttpStatusCode.NoContent, join.StatusCode);
            Assert.Equal(HttpStatusCode.NoContent, (await student.PostAsync($"/api/v1/engagement/challenges/{chReadId}/join", null)).StatusCode);
            var complete = await student.PostAsync($"/api/v1/engagement/challenges/{chReadId}/complete", null);
            Assert.Equal(HttpStatusCode.OK, complete.StatusCode);
            var completed = await complete.J();
            Assert.Equal(150, completed.GetProperty("points").GetInt32());
            Assert.True(completed.GetProperty("completed").GetBoolean());
            var again = await student.PostAsync($"/api/v1/engagement/challenges/{chReadId}/complete", null);
            Assert.Equal(HttpStatusCode.Conflict, again.StatusCode);
            Assert.Equal("already_completed", (await again.J()).GetProperty("code").GetString());

            var endedId = legacyRows.Single(r => r.GetProperty("rewardStafro").GetInt32() == 50).GetProperty("id").GetString();
            var endedJoin = await student.PostAsync($"/api/v1/engagement/challenges/{endedId}/join", null);
            Assert.Equal(HttpStatusCode.Conflict, endedJoin.StatusCode);
            Assert.Equal("challenge_ended", (await endedJoin.J()).GetProperty("code").GetString());

            // ---- Legacy engagement: daily spin
            var spinStatus = await (await student.GetAsync("/api/v1/engagement/spin/status")).J();
            Assert.True(spinStatus.GetProperty("canSpin").GetBoolean());
            Assert.Equal(6, spinStatus.GetProperty("segments").GetArrayLength());
            var spin = await student.PostAsync("/api/v1/engagement/spin", null);
            Assert.Equal(HttpStatusCode.OK, spin.StatusCode);
            var spinResult = await spin.J();
            Assert.Contains(spinResult.GetProperty("points").GetInt32(), new[] { 5, 10, 15, 20, 25, 50 });
            var spinAgain = await student.PostAsync("/api/v1/engagement/spin", null);
            Assert.Equal(HttpStatusCode.Conflict, spinAgain.StatusCode);
            Assert.Equal("already_spun", (await spinAgain.J()).GetProperty("code").GetString());
            var spinAfter = await (await student.GetAsync("/api/v1/engagement/spin/status")).J();
            Assert.False(spinAfter.GetProperty("canSpin").GetBoolean());
            Assert.Equal(JsonValueKind.String, spinAfter.GetProperty("nextAt").ValueKind);

            // ---- Legacy engagement: offers, rewards and redemptions
            var offers = await (await student.GetAsync("/api/v1/engagement/offers")).J();
            var offer = offers.EnumerateArray().Single(o => o.GetProperty("discountPercent").GetInt32() == 25);
            Assert.False(string.IsNullOrWhiteSpace(offer.GetProperty("title").GetString()));
            Assert.Equal("Power Bank", offer.GetProperty("reward").GetProperty("nameEn").GetString());
            var rewardId = offer.GetProperty("reward").GetProperty("id").GetString();
            var reward = await student.GetAsync($"/api/v1/engagement/rewards/{rewardId}");
            Assert.Equal(HttpStatusCode.OK, reward.StatusCode);
            Assert.Equal("Power Bank", (await reward.J()).GetProperty("nameEn").GetString());

            var redemptions = await (await student.GetAsync("/api/v1/engagement/redemptions")).J();
            var redemption = redemptions.EnumerateArray().Single();
            Assert.StartsWith("SLB-", redemption.GetProperty("code").GetString());
            Assert.Equal(stu1.ToString(), redemption.GetProperty("studentId").GetString());
            Assert.Equal("Headphones", redemption.GetProperty("reward").GetProperty("nameEn").GetString());
            var one = await student.GetAsync($"/api/v1/engagement/redemptions/{redemption.GetProperty("id").GetString()}");
            Assert.Equal(HttpStatusCode.OK, one.StatusCode);
        }
        finally
        {
            foreach (var kv in previous) Environment.SetEnvironmentVariable(kv.Key, kv.Value);
            try { if (Directory.Exists(storage)) Directory.Delete(storage, true); } catch { }
        }
    }
    [Fact]
    public async Task Demo_seed_runs_on_every_start_without_duplicates_and_restores_seed_values()
    {
        using var database = new SqlServerTestDatabase();
        var storage = Path.Combine(Path.GetTempPath(), $"saleeb-demo-sync-storage-{Guid.NewGuid():N}");
        var overrides = new Dictionary<string, string?>
        {
            ["ConnectionStrings__Default"] = database.ConnectionString,
            ["Seed__DemoData"] = "true",
            ["Seed__DemoPassword"] = TestApp.Pw,
            ["Seed__DemoDataMode"] = "Sync",
            ["Storage__Path"] = storage,
        };
        var previous = overrides.Keys.ToDictionary(k => k, Environment.GetEnvironmentVariable);
        foreach (var kv in overrides) Environment.SetEnvironmentVariable(kv.Key, kv.Value);
        try
        {
            using var factory = new WebApplicationFactory<Program>();
            using var scope = factory.Services.CreateScope();
            var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
            var cfg = scope.ServiceProvider.GetRequiredService<Microsoft.Extensions.Configuration.IConfiguration>();
            var pw = scope.ServiceProvider.GetRequiredService<Saleeb.Application.Abstractions.IPasswordService>();
            var log = Microsoft.Extensions.Logging.Abstractions.NullLogger.Instance;

            async Task<int[]> Counts() => new[]
            {
                await db.Users.IgnoreQueryFilters().CountAsync(), await db.FamilyMembers.IgnoreQueryFilters().CountAsync(),
                await db.Posts.IgnoreQueryFilters().CountAsync(), await db.Notifications.IgnoreQueryFilters().CountAsync(),
                await db.ContentSettings.IgnoreQueryFilters().CountAsync(), await db.AppSettings.IgnoreQueryFilters().CountAsync(),
                await db.Friendships.IgnoreQueryFilters().CountAsync(), await db.ProfileLayouts.IgnoreQueryFilters().CountAsync(),
                await db.GroupAssignments.IgnoreQueryFilters().CountAsync(), await db.AttendanceRecords.IgnoreQueryFilters().CountAsync(),
            };
            var first = await Counts();
            Assert.True(await db.GroupAssignments.AnyAsync(a => a.AssignmentRole == "student"));
            Assert.False(await db.GroupAssignments.IgnoreQueryFilters().AnyAsync(a => a.IsLeader));
            Assert.Equal(11, first[6]);   // friendships from the former Flutter mock
            Assert.Equal(3, first[7]);    // one published profile layout per family

            // A seeded value edited in the app and a password changed in the app.
            var stu = await db.Users.SingleAsync(u => u.LegacyCode == "STU-0001");
            var originalName = stu.FullName;
            stu.FullName = "edited in the app"; stu.PasswordHash = "changed-in-app";
            await db.SaveChangesAsync();
            db.ChangeTracker.Clear();

            await Seeder.RunAsync(db, pw, cfg, log);   // second start
            db.ChangeTracker.Clear();

            Assert.Equal(first, await Counts());       // no duplicates
            var after = await db.Users.AsNoTracking().SingleAsync(u => u.LegacyCode == "STU-0001");
            Assert.Equal(originalName, after.FullName);           // seed value restored (Sync)
            Assert.Equal("changed-in-app", after.PasswordHash);   // password kept

            // Seed:ResetPasswords puts every demo account back on the configured passwords (admins: their own password).
            var resetCfg = new Microsoft.Extensions.Configuration.ConfigurationBuilder().AddConfiguration(cfg)
                .AddInMemoryCollection(new Dictionary<string, string?> { ["Seed:ResetPasswords"] = "true", ["Seed:DemoAdminPassword"] = "Admin@123" }).Build();
            await Seeder.RunAsync(db, pw, resetCfg, log);
            db.ChangeTracker.Clear();
            var reset = await db.Users.AsNoTracking().SingleAsync(u => u.LegacyCode == "STU-0001");
            Assert.True(pw.Verify(reset.PasswordHash, TestApp.Pw));
            Assert.True(reset.CredentialVersion > after.CredentialVersion);   // old tokens revoked
            var demoAdmin = await db.Users.AsNoTracking().SingleAsync(u => u.LegacyCode == "ADM-1001");
            Assert.True(pw.Verify(demoAdmin.PasswordHash, "Admin@123"));
            Assert.Equal(first, await Counts());
        }
        finally
        {
            foreach (var kv in previous) Environment.SetEnvironmentVariable(kv.Key, kv.Value);
            try { if (Directory.Exists(storage)) Directory.Delete(storage, true); } catch { }
        }
    }
}
