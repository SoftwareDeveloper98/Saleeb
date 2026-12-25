using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text;
using System.Text.Json;
using System.Text.Json.Nodes;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Saleeb.Domain;
using Saleeb.Infrastructure.Persistence;

namespace Saleeb.IntegrationTests;

internal static class TestPhones
{
    private static int _n = 500000;
    public static string Next(string prefix = "012") => prefix + Interlocked.Increment(ref _n);
}

[Collection("api")]
public class PermissionWorkspaceTests
{
    private readonly TestApp _t; public PermissionWorkspaceTests(TestApp t) => _t = t;
    private const string W = "/api/v1/permissions/workspace";
    private const string R = "/api/v1/permissions/custom-roles";

    private static async Task PutRaw(HttpClient c, string url, string raw) =>
        (await c.PutAsync(url, new StringContent(raw, Encoding.UTF8, "application/json"))).EnsureSuccessStatusCode();

    [Fact]
    public async Task Workspace_seeds_default_templates_saves_validates_and_resets()
    {
        var admin = await _t.ClientAsync(); var sec = await _t.ClientAsync(_t.SecA); var stu = await _t.ClientAsync(_t.StuA1);
        var initial = await (await admin.GetAsync(W)).J();
        var original = initial.GetRawText();
        try
        {
            Assert.True(initial.GetProperty("templatesSeeded").GetBoolean());
            Assert.Equal(4, initial.GetProperty("templates").GetArrayLength());
            // Any signed-in member may read the document so the app can evaluate the same rules locally.
            Assert.Equal(HttpStatusCode.OK, (await stu.GetAsync(W)).StatusCode);
            Assert.Equal(HttpStatusCode.Forbidden, (await sec.PostAsync($"{W}/reset", null)).StatusCode);

            var next = JsonNode.Parse(original)!.AsObject();
            next["roles"] = new JsonObject
            {
                ["servant"] = new JsonObject
                {
                    ["gamification"] = new JsonObject
                    {
                        ["actions"] = new JsonObject { ["challenges_view"] = "allow" },
                        ["scope"] = "family",
                    },
                },
            };
            next["policies"] = new JsonObject
            {
                [_t.FamA.ToString()] = new JsonObject
                {
                    ["familyId"] = _t.FamA.ToString(),
                    ["studentPermissionsEnabled"] = true,
                    ["delegation"] = new JsonObject { ["secretary>student"] = new JsonArray("self.view_achievements") },
                    ["lockedDeny"] = new JsonArray("permissions.delegate"),
                },
            };
            var save = await admin.PutAsJsonAsync(W, next);
            Assert.Equal(HttpStatusCode.OK, save.StatusCode);

            var saved = await (await admin.GetAsync(W)).J();
            Assert.Equal("allow", saved.GetProperty("roles").GetProperty("servant").GetProperty("gamification").GetProperty("actions").GetProperty("challenges_view").GetString());
            Assert.Equal("family", saved.GetProperty("roles").GetProperty("servant").GetProperty("gamification").GetProperty("scope").GetString());
            var policy = saved.GetProperty("policies").GetProperty(_t.FamA.ToString());
            Assert.True(policy.GetProperty("studentPermissionsEnabled").GetBoolean());
            Assert.Equal("permissions.delegate", policy.GetProperty("lockedDeny")[0].GetString());

            // structural validation for admin writes
            var bad = JsonNode.Parse(original)!.AsObject();
            bad["roles"] = new JsonObject { ["servant"] = new JsonObject { ["not_a_module"] = new JsonObject { ["actions"] = new JsonObject { ["view"] = "allow" } } } };
            var badRes = await admin.PutAsJsonAsync(W, bad);
            Assert.Equal(HttpStatusCode.BadRequest, badRes.StatusCode);
            Assert.Equal("validation", (await badRes.J()).GetProperty("code").GetString());

            var badPolicy = JsonNode.Parse(original)!.AsObject();
            badPolicy["policies"] = new JsonObject { ["00000000-0000-0000-0000-000000000001"] = new JsonObject { ["familyId"] = "00000000-0000-0000-0000-000000000001" } };
            Assert.Equal(HttpStatusCode.BadRequest, (await admin.PutAsJsonAsync(W, badPolicy)).StatusCode);

            // reset clears everything and keeps an audit trail; templates are seeded again on the next read
            var reset = await admin.PostAsync($"{W}/reset", null);
            Assert.Equal(HttpStatusCode.OK, reset.StatusCode);
            var rj = await reset.J();
            Assert.Empty(rj.GetProperty("roles").EnumerateObject());
            Assert.Contains(rj.GetProperty("audit").EnumerateArray(), a => a.GetProperty("summary").GetString() == "reset");
            var after = await (await admin.GetAsync(W)).J();
            Assert.Equal(4, after.GetProperty("templates").GetArrayLength());
            Assert.True(after.GetProperty("templatesSeeded").GetBoolean());
            Assert.Empty(after.GetProperty("roles").EnumerateObject());
        }
        finally { await PutRaw(admin, W, original); }
    }

    [Fact]
    public async Task Admin_controls_student_abilities_for_all_students_and_per_student()
    {
        var admin = await _t.ClientAsync(); var stu = await _t.ClientAsync(_t.StuA1); var stuB = await _t.ClientAsync(_t.StuA1b);
        var board = $"/api/v1/families/{_t.FamA}/gamification/leaderboard";
        var original = (await (await admin.GetAsync(W)).J()).GetRawText();
        try
        {
            Assert.Equal(HttpStatusCode.OK, (await stu.GetAsync(board)).StatusCode);

            // All students: leaderboards off. One student keeps them through a personal allow.
            var ws = JsonNode.Parse(original)!.AsObject();
            ws["roles"] = new JsonObject { ["student"] = new JsonObject { ["self"] = new JsonObject { ["actions"] = new JsonObject { ["view_leaderboards"] = "deny" } } } };
            ws["users"] = new JsonObject { [_t.StuA1b.ToString()] = new JsonObject { ["self"] = new JsonObject { ["actions"] = new JsonObject { ["view_leaderboards"] = "allow" } } } };
            Assert.Equal(HttpStatusCode.OK, (await admin.PutAsJsonAsync(W, ws)).StatusCode);

            var denied = await stu.GetAsync(board);
            Assert.Equal(HttpStatusCode.Forbidden, denied.StatusCode);
            Assert.Equal(HttpStatusCode.OK, (await stuB.GetAsync(board)).StatusCode);
            Assert.Equal(HttpStatusCode.OK, (await admin.GetAsync(board)).StatusCode);
            var mine = await (await stu.GetAsync("/api/v1/permissions/me")).J();
            Assert.DoesNotContain(mine.EnumerateArray(), k => k.GetString() == "self.view_leaderboards");
            Assert.Contains(mine.EnumerateArray(), k => k.GetString() == "self.view_challenges");

            // Students only hold `self` abilities; staff roles never hold them.
            var bad = JsonNode.Parse(original)!.AsObject();
            bad["roles"] = new JsonObject { ["student"] = new JsonObject { ["events"] = new JsonObject { ["actions"] = new JsonObject { ["view"] = "allow" } } } };
            Assert.Equal(HttpStatusCode.BadRequest, (await admin.PutAsJsonAsync(W, bad)).StatusCode);
            bad["roles"] = new JsonObject { ["servant"] = new JsonObject { ["self"] = new JsonObject { ["actions"] = new JsonObject { ["edit_profile"] = "deny" } } } };
            Assert.Equal(HttpStatusCode.BadRequest, (await admin.PutAsJsonAsync(W, bad)).StatusCode);
            bad["roles"] = new JsonObject { ["admin"] = new JsonObject { ["events"] = new JsonObject { ["actions"] = new JsonObject { ["view"] = "deny" } } } };
            Assert.Equal(HttpStatusCode.BadRequest, (await admin.PutAsJsonAsync(W, bad)).StatusCode);
        }
        finally { await PutRaw(admin, W, original); }
        Assert.Equal(HttpStatusCode.OK, (await stu.GetAsync(board)).StatusCode);
    }

    [Fact]
    public async Task Delegated_workspace_save_only_allows_scoped_user_grants_and_never_role_changes()
    {
        var admin = await _t.ClientAsync(); var sec = await _t.ClientAsync(_t.SecA); var secB = await _t.ClientAsync(_t.SecB);
        var (servId, _) = _t.NewUser(Roles.Servant, _t.FamA, _t.GroupA1);
        var original = (await (await admin.GetAsync(W)).J()).GetRawText();
        try
        {
            var ws = JsonNode.Parse(original)!.AsObject();
            ws["roles"] = new JsonObject
            {
                ["servant"] = new JsonObject
                {
                    ["events"] = new JsonObject { ["actions"] = new JsonObject { ["view"] = "allow" }, ["scope"] = "family" },
                },
            };
            Assert.Equal(HttpStatusCode.OK, (await admin.PutAsJsonAsync(W, ws)).StatusCode);

            // secretary adds a delegatable permission they hold to a servant of their family
            var secView = (await (await sec.GetAsync(W)).J()).GetRawText();
            var edit = JsonNode.Parse(secView)!.AsObject();
            edit["users"] ??= new JsonObject();
            edit["users"]![servId.ToString()] = new JsonObject
            {
                ["gamification"] = new JsonObject { ["actions"] = new JsonObject { ["challenges_view"] = "allow" } },
            };
            var ok = await sec.PutAsJsonAsync(W, edit);
            Assert.Equal(HttpStatusCode.OK, ok.StatusCode);
            var saved = await ok.J();
            var meta = saved.GetProperty("users").GetProperty(servId.ToString()).GetProperty("gamification");
            Assert.Equal("allow", meta.GetProperty("actions").GetProperty("challenges_view").GetString());
            Assert.Equal("allow", meta.GetProperty("actions").GetProperty("view").GetString()); // implicit view allow
            Assert.Equal(_t.SecA.ToString(), meta.GetProperty("meta").GetProperty("challenges_view").GetProperty("by").GetString());
            Assert.Equal(Roles.Secretary, meta.GetProperty("meta").GetProperty("challenges_view").GetProperty("role").GetString());

            // role-level grants are admin-only
            var roleEdit = JsonNode.Parse(secView)!.AsObject();
            roleEdit["roles"] ??= new JsonObject();
            var roleServant = roleEdit["roles"]!["servant"] as JsonObject ?? new JsonObject();
            roleServant["events"] = new JsonObject { ["actions"] = new JsonObject { ["create"] = "allow" }, ["scope"] = "family" };
            roleEdit["roles"]!["servant"] = roleServant;
            Assert.Equal(HttpStatusCode.Forbidden, (await sec.PutAsJsonAsync(W, roleEdit)).StatusCode);

            // a permission that is not delegatable cannot be granted by a secretary
            var forbiddenPerm = JsonNode.Parse(secView)!.AsObject();
            forbiddenPerm["users"] ??= new JsonObject();
            forbiddenPerm["users"]![servId.ToString()] = new JsonObject
            {
                ["gamification"] = new JsonObject { ["actions"] = new JsonObject { ["settings_manage"] = "allow" } },
            };
            Assert.Equal(HttpStatusCode.Forbidden, (await sec.PutAsJsonAsync(W, forbiddenPerm)).StatusCode);

            // targets above the caller or in another family are refused
            var otherFamily = JsonNode.Parse(secView)!.AsObject();
            otherFamily["users"] ??= new JsonObject();
            otherFamily["users"]![_t.SecB.ToString()] = new JsonObject
            {
                ["events"] = new JsonObject { ["actions"] = new JsonObject { ["view"] = "allow" } },
            };
            Assert.Equal(HttpStatusCode.Forbidden, (await sec.PutAsJsonAsync(W, otherFamily)).StatusCode);

            // narrowing to a group of another family is refused
            var foreignGroup = JsonNode.Parse(secView)!.AsObject();
            foreignGroup["users"] ??= new JsonObject();
            foreignGroup["users"]![servId.ToString()] = new JsonObject
            {
                ["events"] = new JsonObject
                {
                    ["actions"] = new JsonObject { ["view"] = "allow" },
                    ["groupIds"] = new JsonArray(_t.GroupB1.ToString()),
                },
            };
            Assert.Equal(HttpStatusCode.Forbidden, (await sec.PutAsJsonAsync(W, foreignGroup)).StatusCode);
        }
        finally { await PutRaw(admin, W, original); }
    }

    [Fact]
    public async Task Custom_roles_are_admin_managed_normalized_and_assignable()
    {
        var admin = await _t.ClientAsync(); var sec = await _t.ClientAsync(_t.SecA);
        var (servId, _) = _t.NewUser(Roles.Servant, _t.FamA, _t.GroupA1);
        var original = (await (await admin.GetAsync(R)).J()).GetRawText();
        try
        {
            Assert.Equal(HttpStatusCode.Forbidden, (await sec.PutAsJsonAsync(R, new { roles = Array.Empty<object>(), assignments = new { } })).StatusCode);

            var put = await admin.PutAsJsonAsync(R, new
            {
                roles = new object[]
                {
                    new { id = "role-a", nameAr = "دور", nameEn = "Role A", baseRole = "servant", scopes = new Dictionary<string, string> { ["awardPoints"] = "classes", ["bogus"] = "all", ["manageEvents"] = "galaxy" } },
                    new { id = "role-b", nameAr = "", nameEn = "Role B", baseRole = "admin", scopes = new Dictionary<string, string> { ["manageEvents"] = "family" } },
                },
                assignments = new Dictionary<string, string> { [servId.ToString()] = "role-a", ["bad-user"] = "missing-role" },
            });
            Assert.Equal(HttpStatusCode.OK, put.StatusCode);
            var saved = await put.J();
            var roles = saved.GetProperty("roles").EnumerateArray().ToList();
            Assert.Equal(2, roles.Count);
            var roleA = roles.First(x => x.GetProperty("id").GetString() == "role-a");
            Assert.Equal("servant", roleA.GetProperty("baseRole").GetString());
            Assert.Equal("classes", roleA.GetProperty("scopes").GetProperty("awardPoints").GetString());
            Assert.False(roleA.GetProperty("scopes").TryGetProperty("bogus", out _));
            Assert.False(roleA.GetProperty("scopes").TryGetProperty("manageEvents", out _));
            var roleB = roles.First(x => x.GetProperty("id").GetString() == "role-b");
            Assert.Equal("servant", roleB.GetProperty("baseRole").GetString()); // invalid base role falls back to servant
            Assert.Equal("role-b", roleB.GetProperty("nameAr").GetString()); // blank names fall back to the id
            Assert.False(saved.GetProperty("assignments").TryGetProperty("bad-user", out _));
            Assert.Equal("role-a", saved.GetProperty("assignments").GetProperty(servId.ToString()).GetString());

            // assign / clear via the dedicated route
            Assert.Equal(HttpStatusCode.Forbidden, (await sec.PutAsJsonAsync($"/api/v1/permissions/users/{servId}/custom-role", new { customRoleId = "role-a" })).StatusCode);
            Assert.Equal(HttpStatusCode.BadRequest, (await admin.PutAsJsonAsync($"/api/v1/permissions/users/{servId}/custom-role", new { customRoleId = "missing" })).StatusCode);
            Assert.Equal(HttpStatusCode.BadRequest, (await admin.PutAsJsonAsync($"/api/v1/permissions/users/{_t.StuA1}/custom-role", new { customRoleId = "role-a" })).StatusCode);
            Assert.Equal(HttpStatusCode.NotFound, (await admin.PutAsJsonAsync($"/api/v1/permissions/users/{Guid.NewGuid()}/custom-role", new { customRoleId = "role-a" })).StatusCode);

            var assigned = await admin.PutAsJsonAsync($"/api/v1/permissions/users/{servId}/custom-role", new { customRoleId = "role-b" });
            Assert.Equal(HttpStatusCode.OK, assigned.StatusCode);
            Assert.Equal("role-b", (await assigned.J()).GetProperty("assignments").GetProperty(servId.ToString()).GetString());
            var cleared = await admin.PutAsJsonAsync($"/api/v1/permissions/users/{servId}/custom-role", new { customRoleId = (string?)null });
            Assert.Equal(HttpStatusCode.OK, cleared.StatusCode);
            Assert.False((await cleared.J()).GetProperty("assignments").TryGetProperty(servId.ToString(), out _));
        }
        finally { await PutRaw(admin, R, original); }
    }
}

[Collection("api")]
public class AccountBreakdownTests
{
    private readonly TestApp _t; public AccountBreakdownTests(TestApp t) => _t = t;
    private const string A = "/api/v1/accounts";
    private const string R = "/api/v1/permissions/custom-roles";

    [Fact]
    public async Task Account_breakdown_fields_and_custom_role_roundtrip()
    {
        var admin = await _t.ClientAsync(); var sec = await _t.ClientAsync(_t.SecA);
        var original = (await (await admin.GetAsync(R)).J()).GetRawText();
        try
        {
            (await admin.PutAsJsonAsync(R, new
            {
                roles = new object[]
                {
                    new { id = "role-acc", nameAr = "دور الحساب", nameEn = "Account Role", baseRole = "servant", scopes = new Dictionary<string, string> { ["awardPoints"] = "classes" } },
                },
                assignments = new Dictionary<string, string>(),
            })).EnsureSuccessStatusCode();

            // --- staff account with breakdown + custom role (admin only)
            var phone = TestPhones.Next();
            var badRole = await admin.PostAsJsonAsync(A, new { role = "servant", fullName = "Servant Bad", phone = TestPhones.Next(), familyId = _t.FamA, groupIds = new[] { _t.GroupA1 }, customRoleId = "no-such-role" });
            Assert.Equal(HttpStatusCode.BadRequest, badRole.StatusCode);
            Assert.Equal("validation", (await badRole.J()).GetProperty("code").GetString());

            var create = await admin.PostAsJsonAsync(A, new
            {
                role = "servant", fullName = "Servant Breakdown", phone, familyId = _t.FamA, groupIds = new[] { _t.GroupA1 },
                confessionFather = "Fr. John", confessionChurch = "St. Mark", isDeacon = true, bio = "bio here", customRoleId = "role-acc",
            });
            Assert.Equal(HttpStatusCode.Created, create.StatusCode);
            var sid = (await create.J()).GetProperty("id").GetGuid();

            var detail = await (await admin.GetAsync($"{A}/{sid}")).J();
            Assert.Equal("role-acc", detail.GetProperty("row").GetProperty("customRoleId").GetString());
            Assert.Equal("role-acc", detail.GetProperty("customRoleId").GetString());
            Assert.Equal("Fr. John", detail.GetProperty("confessionFather").GetString());
            Assert.Equal("St. Mark", detail.GetProperty("confessionChurch").GetString());
            Assert.True(detail.GetProperty("isDeacon").GetBoolean());
            Assert.Equal("bio here", detail.GetProperty("bio").GetString());

            var list = await (await admin.GetAsync($"{A}?role=servant&familyId={_t.FamA}&pageSize=100")).J();
            Assert.True(list.TryGetProperty("items", out var items), list.GetRawText());
            var row = items.EnumerateArray().First(x => x.GetProperty("id").GetGuid() == sid);
            Assert.Equal("role-acc", row.GetProperty("customRoleId").GetString());

            // update: null leaves the assignment, "" clears it, an id assigns it again
            var noChange = await admin.PutAsJsonAsync($"{A}/{sid}", new { fullName = "Servant Breakdown 2", confessionFather = "Fr. New" });
            Assert.Equal(HttpStatusCode.OK, noChange.StatusCode);
            var changed = await noChange.J();
            Assert.Equal("role-acc", changed.GetProperty("row").GetProperty("customRoleId").GetString());
            Assert.Equal("Fr. New", changed.GetProperty("confessionFather").GetString());
            Assert.Equal("St. Mark", changed.GetProperty("confessionChurch").GetString()); // null = unchanged

            var clear = await admin.PutAsJsonAsync($"{A}/{sid}", new { fullName = "Servant Breakdown 2", customRoleId = "" });
            Assert.Equal(HttpStatusCode.OK, clear.StatusCode);
            Assert.False((await clear.J()).GetProperty("row").TryGetProperty("customRoleId", out var c1) && c1.ValueKind != JsonValueKind.Null);

            var setAgain = await admin.PutAsJsonAsync($"{A}/{sid}", new { fullName = "Servant Breakdown 2", customRoleId = "role-acc" });
            Assert.Equal(HttpStatusCode.OK, setAgain.StatusCode);
            Assert.Equal("role-acc", (await setAgain.J()).GetProperty("row").GetProperty("customRoleId").GetString());

            // non-admin staff: custom role assignment is admin-only, and students can never hold a custom role
            var secEdit = await sec.PutAsJsonAsync($"{A}/{sid}", new { fullName = "Servant Breakdown 3" });
            Assert.Equal(HttpStatusCode.OK, secEdit.StatusCode);
            Assert.Equal(HttpStatusCode.Forbidden, (await sec.PutAsJsonAsync($"{A}/{sid}", new { fullName = "Servant Breakdown 3", customRoleId = "role-acc" })).StatusCode);
            var secCreate = await sec.PostAsJsonAsync(A, new { role = "servant", fullName = "Servant By Sec", phone = TestPhones.Next(), familyId = _t.FamA, groupIds = new[] { _t.GroupA1 }, customRoleId = "role-acc" });
            Assert.Equal(HttpStatusCode.Forbidden, secCreate.StatusCode);
            var stuRole = await admin.PostAsJsonAsync(A, new { role = "student", fullName = "Student Custom", phone = TestPhones.Next(), familyId = _t.FamA, groupId = _t.GroupA1, customRoleId = "role-acc" });
            Assert.Equal(HttpStatusCode.BadRequest, stuRole.StatusCode);

            // --- student account: guardian/parent phones + shared breakdown fields
            var stuCreate = await admin.PostAsJsonAsync(A, new
            {
                role = "student", fullName = "Student Breakdown", phone = TestPhones.Next(), familyId = _t.FamA, groupId = _t.GroupA1,
                guardianName = "Guardian Name", guardianPhone = "01234567890", fatherPhone = "01234567891", motherPhone = "01234567892",
                confessionFather = "Fr. X", confessionChurch = "Church Y", isDeacon = false, bio = "student bio",
            });
            Assert.Equal(HttpStatusCode.Created, stuCreate.StatusCode);
            var stuId = (await stuCreate.J()).GetProperty("id").GetGuid();
            var stuDetail = await (await admin.GetAsync($"{A}/{stuId}")).J();
            Assert.Equal("Guardian Name", stuDetail.GetProperty("guardianName").GetString());
            Assert.Equal("01234567890", stuDetail.GetProperty("guardianPhone").GetString());
            Assert.Equal("01234567891", stuDetail.GetProperty("fatherPhone").GetString());
            Assert.Equal("01234567892", stuDetail.GetProperty("motherPhone").GetString());
            Assert.Equal("student bio", stuDetail.GetProperty("bio").GetString());
            Assert.Equal("Fr. X", stuDetail.GetProperty("confessionFather").GetString());
            Assert.Equal("Church Y", stuDetail.GetProperty("confessionChurch").GetString());
            Assert.False(stuDetail.GetProperty("isDeacon").GetBoolean());

            var stuUpd = await admin.PutAsJsonAsync($"{A}/{stuId}", new { fullName = "Student Breakdown 2", guardianName = "Guardian 2", fatherPhone = "01234567893" });
            Assert.Equal(HttpStatusCode.OK, stuUpd.StatusCode);
            var upd = await stuUpd.J();
            Assert.Equal("Guardian 2", upd.GetProperty("guardianName").GetString());
            Assert.Equal("01234567893", upd.GetProperty("fatherPhone").GetString());
            Assert.Equal("01234567892", upd.GetProperty("motherPhone").GetString()); // null = unchanged
        }
        finally
        {
            await admin.PutAsync(R, new StringContent(original, Encoding.UTF8, "application/json"));
        }
    }
}

[Collection("api")]
public class RecoveryCodeTests
{
    private readonly TestApp _t; public RecoveryCodeTests(TestApp t) => _t = t;
    private const string RequestUrl = "/api/v1/auth/password-reset/request";
    private const string ConfirmUrl = "/api/v1/auth/password-reset/confirm";

    [Fact]
    public async Task Request_confirm_rotates_password_revokes_sessions_and_limits_attempts()
    {
        var anon = _t.Anonymous();
        var (sid, phone) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA1);

        // unknown account: same 200 shape, no code; known account: demo code echoed in Development/testing
        var unknown = await anon.PostAsJsonAsync(RequestUrl, new { identifier = "01999999999" });
        Assert.Equal(HttpStatusCode.OK, unknown.StatusCode);
        Assert.Equal(JsonValueKind.Null, (await unknown.J()).GetProperty("code").ValueKind);

        var legacy = await anon.PostAsJsonAsync(RequestUrl, new { identifier = phone });
        Assert.Equal(JsonValueKind.Null, (await legacy.J()).GetProperty("code").ValueKind);
        var req = await anon.PostAsJsonAsync(RequestUrl, new { identifier = _t.NationalIdOf(sid) });
        Assert.Equal(HttpStatusCode.OK, req.StatusCode);
        Assert.Equal("123456", (await req.J()).GetProperty("code").GetString());

        // malformed code fails model validation
        var malformed = await anon.PostAsJsonAsync(ConfirmUrl, new { identifier = _t.NationalIdOf(sid), code = "12345", newPassword = "NewPassw0rd!y" });
        Assert.Equal(HttpStatusCode.BadRequest, malformed.StatusCode);
        // wrong code fails with the `code` field
        var wrong = await anon.PostAsJsonAsync(ConfirmUrl, new { identifier = _t.NationalIdOf(sid), code = "654321", newPassword = "NewPassw0rd!y" });
        Assert.Equal(HttpStatusCode.BadRequest, wrong.StatusCode);
        var wj = await wrong.J();
        Assert.Equal("validation", wj.GetProperty("code").GetString());
        Assert.True(wj.GetProperty("errors").TryGetProperty("code", out _));

        // existing refresh token is revoked by the reset
        var nationalId = _t.NationalIdOf(sid);
        var rawLogin = await anon.PostAsJsonAsync("/api/v1/auth/login", new { nationalId, password = TestApp.Pw });
        var refresh = (await rawLogin.J()).GetProperty("refreshToken").GetString();
        Assert.NotNull(refresh);

        var confirm = await anon.PostAsJsonAsync(ConfirmUrl, new { identifier = _t.NationalIdOf(sid), code = "123456", newPassword = "NewPassw0rd!y" });
        Assert.Equal(HttpStatusCode.NoContent, confirm.StatusCode);
        // the code is single-use
        Assert.Equal(HttpStatusCode.BadRequest, (await anon.PostAsJsonAsync(ConfirmUrl, new { identifier = _t.NationalIdOf(sid), code = "123456", newPassword = "AnotherPass!9" })).StatusCode);
        // old password is rejected, new one works
        Assert.Equal(HttpStatusCode.Unauthorized, (await anon.PostAsJsonAsync("/api/v1/auth/login", new { nationalId, password = TestApp.Pw })).StatusCode);
        var relogin = await anon.PostAsJsonAsync("/api/v1/auth/login", new { nationalId, password = "NewPassw0rd!y" });
        Assert.Equal(HttpStatusCode.OK, relogin.StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, (await anon.PostAsJsonAsync("/api/v1/auth/refresh", new { refreshToken = refresh })).StatusCode);
    }

    [Fact]
    public async Task Recovery_code_expires_and_locks_after_five_wrong_attempts()
    {
        var anon = _t.Anonymous();

        // expired code
        var (expiryUserId, phone1) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA1);
        Assert.Equal(HttpStatusCode.OK, (await anon.PostAsJsonAsync(RequestUrl, new { identifier = _t.NationalIdOf(expiryUserId) })).StatusCode);
        using (var scope = _t.Factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
            var key = "auth.recovery." + db.Users.Single(u => u.Phone == phone1).Id;
            var row = await db.AppSettings.SingleAsync(s => s.Key == key);
            var node = JsonNode.Parse(row.Json)!.AsObject();
            node["ExpiresAt"] = DateTime.UtcNow.AddMinutes(-1);
            row.Json = node.ToJsonString(); await db.SaveChangesAsync();
        }
        var expired = await anon.PostAsJsonAsync(ConfirmUrl, new { identifier = _t.NationalIdOf(expiryUserId), code = "123456", newPassword = "NewPassw0rd!y" });
        Assert.Equal(HttpStatusCode.BadRequest, expired.StatusCode);
        Assert.True((await expired.J()).GetProperty("errors").TryGetProperty("code", out _));

        // five wrong attempts consume the code
        var (lockoutUserId, _) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA1);
        Assert.Equal(HttpStatusCode.OK, (await anon.PostAsJsonAsync(RequestUrl, new { identifier = _t.NationalIdOf(lockoutUserId) })).StatusCode);
        for (var i = 0; i < 5; i++)
            Assert.Equal(HttpStatusCode.BadRequest, (await anon.PostAsJsonAsync(ConfirmUrl, new { identifier = _t.NationalIdOf(lockoutUserId), code = "111111", newPassword = "NewPassw0rd!y" })).StatusCode);
        var locked = await anon.PostAsJsonAsync(ConfirmUrl, new { identifier = _t.NationalIdOf(lockoutUserId), code = "123456", newPassword = "NewPassw0rd!y" });
        Assert.Equal(HttpStatusCode.BadRequest, locked.StatusCode);
        Assert.True((await locked.J()).GetProperty("errors").TryGetProperty("code", out _));

        // a fresh request issues a new usable code
        var again = await anon.PostAsJsonAsync(RequestUrl, new { identifier = _t.NationalIdOf(lockoutUserId) });
        Assert.Equal("123456", (await again.J()).GetProperty("code").GetString());
        // a weak new password is refused without consuming the code
        var weak = await anon.PostAsJsonAsync(ConfirmUrl, new { identifier = _t.NationalIdOf(lockoutUserId), code = "123456", newPassword = "short" });
        Assert.Equal(HttpStatusCode.BadRequest, weak.StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await anon.PostAsJsonAsync(ConfirmUrl, new { identifier = _t.NationalIdOf(lockoutUserId), code = "123456", newPassword = "StrongPassw0rd!z" })).StatusCode);
    }
}

[Collection("api")]
public class GamificationNewRulesTests
{
    private readonly TestApp _t; public GamificationNewRulesTests(TestApp t) => _t = t;
    private string G => $"/api/v1/families/{_t.FamA}/gamification";
    private static DateTime Now => DateTime.UtcNow;

    [Fact]
    public async Task Servant_max_points_is_enforced_on_challenge_creation_and_awards()
    {
        var admin = await _t.ClientAsync(); var sec = await _t.ClientAsync(_t.SecA);
        var (servId, servPhone) = _t.NewUser(Roles.Servant, _t.FamA, _t.GroupA1);
        var serv = await _t.ClientAsync(phone: servPhone);
        var (stuId, _) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA1);
        var original = (await (await admin.GetAsync($"{G}/config")).J()).GetRawText();

        async Task PutMax(int max)
        {
            var cfg = JsonNode.Parse(original)!.AsObject();
            cfg["servantMaxPoints"] = max;
            (await admin.PutAsJsonAsync($"{G}/config", cfg)).EnsureSuccessStatusCode();
        }

        try
        {
            await PutMax(300);
            object Challenge(int points) => new { title = "Servant challenge", points, startsAt = Now.AddHours(-1), endsAt = Now.AddDays(1), requiresReview = false, groupId = _t.GroupA1 };

            // default cap 300
            var tooBig = await serv.PostAsJsonAsync($"{G}/challenges", Challenge(301));
            Assert.Equal(HttpStatusCode.BadRequest, tooBig.StatusCode);
            var tj = await tooBig.J();
            Assert.Equal("validation", tj.GetProperty("code").GetString());
            Assert.True(tj.GetProperty("errors").TryGetProperty("points", out _));
            Assert.Equal(HttpStatusCode.Created, (await serv.PostAsJsonAsync($"{G}/challenges", Challenge(300))).StatusCode);

            // tightened family setting
            await PutMax(50);
            var over = await serv.PostAsJsonAsync($"{G}/challenges", Challenge(51));
            Assert.Equal(HttpStatusCode.BadRequest, over.StatusCode);
            Assert.True((await over.J()).GetProperty("errors").TryGetProperty("points", out _));
            Assert.Equal(HttpStatusCode.Created, (await serv.PostAsJsonAsync($"{G}/challenges", Challenge(50))).StatusCode);

            // the secretary is not capped by the servant setting
            Assert.Equal(HttpStatusCode.Created, (await sec.PostAsJsonAsync($"{G}/challenges", new { title = "Secretary challenge", points = 500, startsAt = Now.AddHours(-1), endsAt = Now.AddDays(1), requiresReview = false, groupId = _t.GroupA1 })).StatusCode);

            // award endpoint: a servant needs the distribute grant and is capped per award
            var grant = await admin.PutAsJsonAsync($"/api/v1/permissions/users/{servId}", new { familyId = _t.FamA, grants = new[] { new { key = "gamification.points_distribute", effect = "allow" } } });
            Assert.Equal(HttpStatusCode.OK, grant.StatusCode);
            var awardOver = await serv.PostAsJsonAsync($"{G}/points", new { studentId = stuId, amount = 51, reason = "too many points" });
            Assert.Equal(HttpStatusCode.BadRequest, awardOver.StatusCode);
            Assert.True((await awardOver.J()).GetProperty("errors").TryGetProperty("amount", out _));
            Assert.Equal(HttpStatusCode.Created, (await serv.PostAsJsonAsync($"{G}/points", new { studentId = stuId, amount = 50, reason = "within cap" })).StatusCode);
            Assert.Equal(HttpStatusCode.Created, (await sec.PostAsJsonAsync($"{G}/points", new { studentId = stuId, amount = 500, reason = "secretary award" })).StatusCode);
        }
        finally
        {
            await admin.PutAsync($"{G}/config", new StringContent(original, Encoding.UTF8, "application/json"));
        }
    }

    [Fact]
    public async Task Multi_group_competitions_need_scope_permission_and_reach_every_selected_group()
    {
        var sec = await _t.ClientAsync(_t.SecA);
        var (s1, p1) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA1);
        var (s2, p2) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA2);
        var stu1 = await _t.ClientAsync(phone: p1); var stu2 = await _t.ClientAsync(phone: p2);
        var (servId, servPhone) = _t.NewUser(Roles.Servant, _t.FamA, _t.GroupA1);
        var serv = await _t.ClientAsync(phone: servPhone);
        object Comp(string scope, Guid? group, Guid[]? groups = null) => new { title = "Multi group cup", scope, groupId = group, groupIds = groups, startsAt = Now.AddDays(-1), endsAt = Now.AddDays(2), winnerPoints = 0 };

        // validation
        Assert.Equal(HttpStatusCode.BadRequest, (await sec.PostAsJsonAsync($"{G}/competitions", Comp("groups", null, Array.Empty<Guid>()))).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await sec.PostAsJsonAsync($"{G}/competitions", Comp("groups", null, new[] { _t.GroupA1, _t.GroupB1 }))).StatusCode);

        // a servant cannot create a competition spanning several groups (missing competitions_manage_scope)
        Assert.Equal(HttpStatusCode.Forbidden, (await serv.PostAsJsonAsync($"{G}/competitions", Comp("groups", null, new[] { _t.GroupA1, _t.GroupA2 }))).StatusCode);
        var single = await serv.PostAsJsonAsync($"{G}/competitions", Comp("groups", null, new[] { _t.GroupA1 }));
        Assert.Equal(HttpStatusCode.Created, single.StatusCode);

        // secretary creates a two-group competition
        var created = await sec.PostAsJsonAsync($"{G}/competitions", Comp("groups", null, new[] { _t.GroupA1, _t.GroupA2 }));
        Assert.Equal(HttpStatusCode.Created, created.StatusCode);
        var comp = await created.J(); var cid = comp.GetProperty("id").GetGuid();
        Assert.Equal("groups", comp.GetProperty("scope").GetString());
        Assert.Equal(2, comp.GetProperty("groupIds").GetArrayLength());
        Assert.Equal(HttpStatusCode.OK, (await sec.PostAsync($"{G}/competitions/{cid}/publish", null)).StatusCode);

        // both groups see it; a student of group 2 can join, and an outsider cannot
        foreach (var stu in new[] { stu1, stu2 })
        {
            var list = await (await stu.GetAsync($"{G}/competitions?pageSize=100")).J();
            Assert.Contains(list.GetProperty("items").EnumerateArray(), x => x.GetProperty("id").GetGuid() == cid);
            Assert.Equal(HttpStatusCode.NoContent, (await stu.PostAsync($"{G}/competitions/{cid}/join", null)).StatusCode);
        }
        var (_, phoneB) = _t.NewUser(Roles.Student, _t.FamB, _t.GroupB1);
        var stuB = await _t.ClientAsync(phone: phoneB);
        Assert.Equal(HttpStatusCode.NotFound, (await stuB.PostAsync($"/api/v1/families/{_t.FamA}/gamification/competitions/{cid}/join", null)).StatusCode);
    }
}

[Collection("api")]
public class CommunityNewFieldsTests
{
    private readonly TestApp _t; public CommunityNewFieldsTests(TestApp t) => _t = t;
    private string C => $"/api/v1/families/{_t.FamA}/community";

    [Fact]
    public async Task Reel_metadata_author_role_and_reel_comments_are_exposed()
    {
        var sec = await _t.ClientAsync(_t.SecA); var stu = await _t.ClientAsync(_t.StuA1);
        var now = DateTime.UtcNow;
        var cr = await sec.PostAsJsonAsync($"{C}/posts", new { kind = "video", text = "Reel title\nbody", mediaUrl = "/media/r.mp4", durationSeconds = 42, thumbnailUrl = " /media/r.jpg " });
        Assert.Equal(HttpStatusCode.Created, cr.StatusCode);
        var post = await cr.J(); var id = post.GetProperty("id").GetGuid();
        Assert.Equal("secretary", post.GetProperty("authorRole").GetString());
        Assert.Equal(42, post.GetProperty("durationSeconds").GetInt32());
        Assert.Equal("/media/r.jpg", post.GetProperty("thumbnailUrl").GetString());

        // update preserves metadata when omitted, applies duration and clears thumbnail with ""
        var keep = await sec.PutAsJsonAsync($"{C}/posts/{id}", new { kind = "video", text = "Reel title 2\nbody", mediaUrl = "/media/r.mp4" });
        Assert.Equal(HttpStatusCode.OK, keep.StatusCode);
        var kp = await keep.J();
        Assert.Equal(42, kp.GetProperty("durationSeconds").GetInt32()); Assert.Equal("/media/r.jpg", kp.GetProperty("thumbnailUrl").GetString());
        var edit = await sec.PutAsJsonAsync($"{C}/posts/{id}", new { kind = "video", text = "Reel title 3\nbody", mediaUrl = "/media/r.mp4", durationSeconds = 55, thumbnailUrl = "" });
        Assert.Equal(HttpStatusCode.OK, edit.StatusCode);
        var ep = await edit.J();
        Assert.Equal(55, ep.GetProperty("durationSeconds").GetInt32()); Assert.Equal(JsonValueKind.Null, ep.GetProperty("thumbnailUrl").ValueKind);

        // validation ranges
        Assert.Equal(HttpStatusCode.BadRequest, (await sec.PostAsJsonAsync($"{C}/posts", new { kind = "video", text = "bad", mediaUrl = "/media/r.mp4", durationSeconds = -1 })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await sec.PostAsJsonAsync($"{C}/posts", new { kind = "video", text = "bad", mediaUrl = "/media/r.mp4", durationSeconds = 90000 })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await sec.PostAsJsonAsync($"{C}/posts", new { kind = "video", text = "bad", mediaUrl = "/media/r.mp4", thumbnailUrl = "/" + new string('x', 520) })).StatusCode);

        // lists and single reads carry the author role and metadata
        var list = await (await stu.GetAsync($"{C}/posts?kind=video&pageSize=100")).J();
        var item = list.GetProperty("items").EnumerateArray().First(x => x.GetProperty("id").GetGuid() == id);
        Assert.Equal("secretary", item.GetProperty("authorRole").GetString());
        Assert.Equal(55, item.GetProperty("durationSeconds").GetInt32());
        var one = await (await stu.GetAsync($"{C}/posts/{id}")).J();
        Assert.Equal("secretary", one.GetProperty("authorRole").GetString());

        // reels are posts: comments and comment choices work on the same id and expose authorRole
        var secComment = await sec.PostAsJsonAsync($"{C}/posts/{id}/comments", new { text = "Amen" });
        Assert.Equal(HttpStatusCode.Created, secComment.StatusCode);
        Assert.Equal("secretary", (await secComment.J()).GetProperty("authorRole").GetString());
        var stuComment = await stu.PostAsJsonAsync($"{C}/posts/{id}/comments", new { text = "Glory" });
        Assert.Equal(HttpStatusCode.Created, stuComment.StatusCode);
        Assert.Equal("student", (await stuComment.J()).GetProperty("authorRole").GetString());
        Assert.Equal(HttpStatusCode.BadRequest, (await stu.PostAsJsonAsync($"{C}/posts/{id}/comments", new { text = "   " })).StatusCode);
        var comments = await (await stu.GetAsync($"{C}/posts/{id}/comments")).J();
        var cs = comments.GetProperty("items").EnumerateArray().ToList();
        Assert.Contains(cs, c => c.GetProperty("authorRole").GetString() == "secretary");
        Assert.Contains(cs, c => c.GetProperty("authorRole").GetString() == "student");
        Assert.Equal(JsonValueKind.Array, (await (await stu.GetAsync($"{C}/interaction/reel/{id}/comment-choices")).J()).ValueKind);
    }

    [Fact]
    public async Task Text_posts_also_report_author_role()
    {
        var sec = await _t.ClientAsync(_t.SecA); var stu = await _t.ClientAsync(_t.StuA1);
        var cr = await sec.PostAsJsonAsync($"{C}/posts", new { kind = "text", text = "Author role check" });
        Assert.Equal(HttpStatusCode.Created, cr.StatusCode); var created = await cr.J(); var id = created.GetProperty("id").GetGuid();
        Assert.Equal("secretary", created.GetProperty("authorRole").GetString());
        Assert.Equal("secretary", (await (await stu.GetAsync($"{C}/posts/{id}")).J()).GetProperty("authorRole").GetString());
    }
}

[Collection("api")]
public class SocialProfileRelationTests
{
    private readonly TestApp _t; public SocialProfileRelationTests(TestApp t) => _t = t;

    [Fact]
    public async Task Profile_exposes_can_chat_and_rejected_vs_cancelled_relation_states()
    {
        var (aid, aphone) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA1);
        var (bid, bphone) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA2);
        var (servId, servPhone) = _t.NewUser(Roles.Servant, _t.FamA, _t.GroupA1);
        var a = await _t.ClientAsync(phone: aphone); var b = await _t.ClientAsync(phone: bphone); var serv = await _t.ClientAsync(phone: servPhone);
        var sec = await _t.ClientAsync(_t.SecA); var admin = await _t.ClientAsync(); var stuB = await _t.ClientAsync(_t.StuB1);

        async Task<JsonElement> Profile(HttpClient c, Guid id) => await (await c.GetAsync($"/api/v1/users/{id}/profile")).J();

        // canChat mirrors the chat rules: student↔student false, staff↔student of the same family true, admin true, self false
        var pa = await Profile(a, bid);
        Assert.Equal("none", pa.GetProperty("relation").GetString()); Assert.False(pa.GetProperty("canChat").GetBoolean());
        Assert.True((await Profile(a, servId)).GetProperty("canChat").GetBoolean());
        Assert.True((await Profile(serv, aid)).GetProperty("canChat").GetBoolean());
        var self = await Profile(a, aid);
        Assert.Equal("self", self.GetProperty("relation").GetString()); Assert.False(self.GetProperty("canChat").GetBoolean());
        Assert.True((await Profile(sec, bid)).GetProperty("canChat").GetBoolean());
        Assert.True((await Profile(admin, _t.StuB1)).GetProperty("canChat").GetBoolean());
        Assert.Equal(HttpStatusCode.NotFound, (await serv.GetAsync($"/api/v1/users/{_t.StuB1}/profile")).StatusCode); // outside family
        Assert.Equal(HttpStatusCode.OK, (await serv.GetAsync($"/api/v1/users/{aid}/profile")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await a.GetAsync($"/api/v1/users/{_t.StuB1}/profile")).StatusCode);

        // sent → received → declined = rejected for both sides
        Assert.Equal(HttpStatusCode.NoContent, (await a.PostAsync($"/api/v1/social/requests/{bid}", null)).StatusCode);
        Assert.Equal("requestReceived", (await Profile(b, aid)).GetProperty("relation").GetString());
        Assert.Equal("requestSent", (await Profile(a, bid)).GetProperty("relation").GetString());
        Assert.Equal(HttpStatusCode.NoContent, (await b.PostAsync($"/api/v1/social/requests/{aid}/decline", null)).StatusCode);
        Assert.Equal("requestRejected", (await Profile(a, bid)).GetProperty("relation").GetString());
        Assert.Equal("requestRejected", (await Profile(b, aid)).GetProperty("relation").GetString());

        // a new request can be sent, then cancelled = requestCancelled for both sides
        Assert.Equal(HttpStatusCode.NoContent, (await a.PostAsync($"/api/v1/social/requests/{bid}", null)).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await a.DeleteAsync($"/api/v1/social/requests/{bid}")).StatusCode);
        Assert.Equal("requestCancelled", (await Profile(a, bid)).GetProperty("relation").GetString());
        Assert.Equal("requestCancelled", (await Profile(b, aid)).GetProperty("relation").GetString());

        // and a third request accepted becomes friends (canChat stays false between students)
        Assert.Equal(HttpStatusCode.NoContent, (await a.PostAsync($"/api/v1/social/requests/{bid}", null)).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await b.PostAsync($"/api/v1/social/requests/{aid}/accept", null)).StatusCode);
        var friends = await Profile(a, bid);
        Assert.Equal("friends", friends.GetProperty("relation").GetString()); Assert.False(friends.GetProperty("canChat").GetBoolean());
    }
}

[Collection("api")]
public class LegacyEngagementTests
{
    private readonly TestApp _t; public LegacyEngagementTests(TestApp t) => _t = t;
    private const string E = "/api/v1/engagement";
    private string G => $"/api/v1/families/{_t.FamA}/gamification";
    private string Shop => $"/api/v1/families/{_t.FamA}/shop";
    private static DateTime Now => DateTime.UtcNow;

    [Fact]
    public async Task Legacy_achievements_and_challenges_adapt_gamification()
    {
        var admin = await _t.ClientAsync(); var sec = await _t.ClientAsync(_t.SecA);
        var (sid, sphone) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA1);
        var (oid, ophone) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA1);
        var stu = await _t.ClientAsync(phone: sphone); var other = await _t.ClientAsync(phone: ophone);
        var (_, bphone) = _t.NewUser(Roles.Student, _t.FamB, _t.GroupB1); var stuB = await _t.ClientAsync(phone: bphone);

        var ach = await sec.PostAsJsonAsync($"{G}/achievements", new { titleAr = "نجم الأسبوع", titleEn = "Star of the week", icon = "star", pointsThreshold = 15 });
        Assert.Equal(HttpStatusCode.Created, ach.StatusCode); var achId = (await ach.J()).GetProperty("id").GetGuid();

        var draftRes = await sec.PostAsJsonAsync($"{G}/challenges", new { title = "Draft task", description = "d", points = 5, startsAt = Now.AddHours(-1), endsAt = Now.AddDays(1), requiresReview = false, groupId = _t.GroupA1 });
        Assert.Equal(HttpStatusCode.Created, draftRes.StatusCode); var draftId = (await draftRes.J()).GetProperty("id").GetGuid();

        var chRes = await sec.PostAsJsonAsync($"{G}/challenges", new { title = "Legacy task", description = "Do it", points = 20, startsAt = Now.AddHours(-1), endsAt = Now.AddDays(1), requiresReview = false, groupId = _t.GroupA1 });
        Assert.Equal(HttpStatusCode.Created, chRes.StatusCode); var chId = (await chRes.J()).GetProperty("id").GetGuid();
        Assert.Equal(HttpStatusCode.NoContent, (await sec.PostAsync($"{G}/challenges/{chId}/publish", null)).StatusCode);

        // student listing: only active challenges; draft excluded; joined/completed flags start false
        var list = await (await stu.GetAsync($"{E}/challenges")).J();
        Assert.DoesNotContain(list.EnumerateArray(), x => x.GetProperty("id").GetGuid() == draftId);
        var row = list.EnumerateArray().First(x => x.GetProperty("id").GetGuid() == chId);
        Assert.Equal("Legacy task", row.GetProperty("title").GetString());
        Assert.Equal("Do it", row.GetProperty("description").GetString());
        Assert.Equal(20, row.GetProperty("rewardStafro").GetInt32());
        Assert.False(row.GetProperty("joined").GetBoolean()); Assert.False(row.GetProperty("completed").GetBoolean());
        Assert.True(row.GetProperty("endsAt").GetDateTime() > Now);
        Assert.Equal(HttpStatusCode.OK, (await stu.GetAsync($"{E}/challenges?familyId={_t.FamA}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await stu.GetAsync($"{E}/challenges?familyId={_t.FamB}")).StatusCode);

        // achievements list: threshold exposed as Stavro, not yet unlocked
        var achievements = await (await stu.GetAsync($"{E}/achievements")).J();
        var aRow = achievements.EnumerateArray().First(x => x.GetProperty("id").GetGuid() == achId);
        Assert.Equal("نجم الأسبوع", aRow.GetProperty("title").GetString());
        Assert.Equal(15, aRow.GetProperty("stafro").GetInt32());
        Assert.False(aRow.GetProperty("unlocked").GetBoolean());

        // completing without joining is a conflict; non-students and students of another family cannot join
        var notJoined = await stu.PostAsync($"{E}/challenges/{chId}/complete", null);
        Assert.Equal(HttpStatusCode.Conflict, notJoined.StatusCode); Assert.Equal("not_joined", (await notJoined.J()).GetProperty("code").GetString());
        Assert.Equal(HttpStatusCode.Forbidden, (await sec.PostAsync($"{E}/challenges/{chId}/join", null)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await stuB.PostAsync($"{E}/challenges/{chId}/join", null)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await stu.PostAsync($"{E}/challenges/{draftId}/join", null)).StatusCode);

        // join is idempotent; complete credits the points once and unlocks the achievement
        Assert.Equal(HttpStatusCode.NoContent, (await stu.PostAsync($"{E}/challenges/{chId}/join", null)).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await stu.PostAsync($"{E}/challenges/{chId}/join", null)).StatusCode);
        var joined = (await (await stu.GetAsync($"{E}/challenges")).J()).EnumerateArray().First(x => x.GetProperty("id").GetGuid() == chId);
        Assert.True(joined.GetProperty("joined").GetBoolean()); Assert.False(joined.GetProperty("completed").GetBoolean());
        var done = await stu.PostAsync($"{E}/challenges/{chId}/complete", null);
        Assert.Equal(HttpStatusCode.OK, done.StatusCode);
        var dj = await done.J();
        Assert.Equal(20, dj.GetProperty("points").GetInt32()); Assert.True(dj.GetProperty("completed").GetBoolean());
        var again = await stu.PostAsync($"{E}/challenges/{chId}/complete", null);
        Assert.Equal(HttpStatusCode.Conflict, again.StatusCode); Assert.Equal("already_completed", (await again.J()).GetProperty("code").GetString());

        var points = (await (await stu.GetAsync($"{G}/points?pageSize=100")).J()).GetProperty("items").EnumerateArray();
        Assert.Equal(20, points.Sum(x => x.GetProperty("amount").GetInt32()));
        Assert.Contains(points, x => x.GetProperty("sourceType").GetString() == "challenge");

        var completedRow = (await (await stu.GetAsync($"{E}/challenges")).J()).EnumerateArray().First(x => x.GetProperty("id").GetGuid() == chId);
        Assert.True(completedRow.GetProperty("completed").GetBoolean());
        Assert.True((await (await stu.GetAsync($"{E}/achievements")).J()).EnumerateArray().First(x => x.GetProperty("id").GetGuid() == achId).GetProperty("unlocked").GetBoolean());
        Assert.False((await (await other.GetAsync($"{E}/achievements")).J()).EnumerateArray().First(x => x.GetProperty("id").GetGuid() == achId).GetProperty("unlocked").GetBoolean());

        // staff can read the lists (admin without familyId resolves the first family)
        Assert.Equal(HttpStatusCode.OK, (await sec.GetAsync($"{E}/achievements")).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await admin.GetAsync($"{E}/achievements")).StatusCode);
        Assert.Contains((await (await admin.GetAsync($"{E}/achievements")).J()).EnumerateArray(), x => x.GetProperty("id").GetGuid() == achId);
    }

    [Fact]
    public async Task Legacy_daily_spin_is_once_per_student_and_credits_points()
    {
        var sec = await _t.ClientAsync(_t.SecA);
        var (sid, sphone) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA1);
        var (sid2, sphone2) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA2);
        var stu = await _t.ClientAsync(phone: sphone); var stu2 = await _t.ClientAsync(phone: sphone2);

        var status0 = await (await stu.GetAsync($"{E}/spin/status")).J();
        var segments = status0.GetProperty("segments").EnumerateArray().Select(x => x.GetInt32()).ToArray();
        Assert.Equal(new[] { 5, 10, 15, 20, 25, 50 }, segments);
        Assert.True(status0.GetProperty("canSpin").GetBoolean());
        Assert.Equal(JsonValueKind.Null, status0.GetProperty("nextAt").ValueKind);
        // staff cannot spin
        Assert.False((await (await sec.GetAsync($"{E}/spin/status")).J()).GetProperty("canSpin").GetBoolean());
        Assert.Equal(HttpStatusCode.Forbidden, (await sec.PostAsync($"{E}/spin", null)).StatusCode);

        var spin = await stu.PostAsync($"{E}/spin", null);
        Assert.Equal(HttpStatusCode.OK, spin.StatusCode);
        var sj = await spin.J();
        var segIndex = sj.GetProperty("segmentIndex").GetInt32(); var pts = sj.GetProperty("points").GetInt32();
        Assert.InRange(segIndex, 0, segments.Length - 1);
        Assert.Equal(segments[segIndex], pts);

        var status1 = await (await stu.GetAsync($"{E}/spin/status")).J();
        Assert.False(status1.GetProperty("canSpin").GetBoolean());
        var nextAt = status1.GetProperty("nextAt").GetDateTime();
        Assert.True(nextAt > DateTime.UtcNow.AddMinutes(1) && nextAt <= DateTime.UtcNow.AddDays(1));

        var second = await stu.PostAsync($"{E}/spin", null);
        Assert.Equal(HttpStatusCode.Conflict, second.StatusCode); Assert.Equal("already_spun", (await second.J()).GetProperty("code").GetString());

        var ledger = (await (await stu.GetAsync($"{G}/points?pageSize=100")).J()).GetProperty("items").EnumerateArray().ToList();
        Assert.Equal(pts, ledger.Sum(x => x.GetProperty("amount").GetInt32()));
        Assert.Contains(ledger, x => x.GetProperty("sourceType").GetString() == "spin");

        // another student spins independently
        Assert.True((await (await stu2.GetAsync($"{E}/spin/status")).J()).GetProperty("canSpin").GetBoolean());
        Assert.Equal(HttpStatusCode.OK, (await stu2.PostAsync($"{E}/spin", null)).StatusCode);
        // explicit family works too (and foreign family is hidden)
        var (_, bphone) = _t.NewUser(Roles.Student, _t.FamB, _t.GroupB1); var stuB = await _t.ClientAsync(phone: bphone);
        Assert.Equal(HttpStatusCode.NotFound, (await stuB.GetAsync($"{E}/spin/status?familyId={_t.FamA}")).StatusCode);
    }

    [Fact]
    public async Task Legacy_offers_rewards_and_redemptions_adapt_the_shop()
    {
        var sec = await _t.ClientAsync(_t.SecA);
        var (sid, sphone) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA1);
        var (_, ophone) = _t.NewUser(Roles.Student, _t.FamA, _t.GroupA1);
        var stu = await _t.ClientAsync(phone: sphone); var other = await _t.ClientAsync(phone: ophone);

        var pRes = await sec.PostAsJsonAsync($"{Shop}/products", new { nameAr = "هدية", nameEn = "Gift", price = 30, stock = 5, status = "active" });
        Assert.Equal(HttpStatusCode.Created, pRes.StatusCode); var pid = (await pRes.J()).GetProperty("id").GetGuid();
        var p2Res = await sec.PostAsJsonAsync($"{Shop}/products", new { nameAr = "مخفي", nameEn = "Hidden", price = 10, stock = 5, status = "hidden" });
        Assert.Equal(HttpStatusCode.Created, p2Res.StatusCode); var hiddenId = (await p2Res.J()).GetProperty("id").GetGuid();
        Assert.Equal(HttpStatusCode.Created, (await sec.PostAsJsonAsync($"{Shop}/currency/distribute", new { studentId = sid, amount = 100, note = "t" })).StatusCode);

        var oRes = await sec.PostAsJsonAsync($"{Shop}/offers", new { productId = pid, discountPercent = 20, startsAt = Now.AddHours(-1), endsAt = Now.AddHours(1), published = true });
        Assert.Equal(HttpStatusCode.Created, oRes.StatusCode); var offerId = (await oRes.J()).GetProperty("id").GetGuid();

        // offers: live published offers mapped to a product reward
        var offers = await (await stu.GetAsync($"{E}/offers")).J();
        var offer = offers.EnumerateArray().First(x => x.GetProperty("id").GetGuid() == offerId);
        Assert.Equal("هدية", offer.GetProperty("title").GetString());
        Assert.Equal(20, offer.GetProperty("discountPercent").GetInt32());
        Assert.Equal(pid, offer.GetProperty("reward").GetProperty("id").GetGuid());
        Assert.Equal(30, offer.GetProperty("reward").GetProperty("price").GetInt32());
        Assert.True(offer.GetProperty("endsAt").GetDateTime() > Now);
        Assert.Equal(HttpStatusCode.OK, (await sec.GetAsync($"{E}/offers")).StatusCode);
        var (_, bphone) = _t.NewUser(Roles.Student, _t.FamB, _t.GroupB1);
        var stuB = await _t.ClientAsync(phone: bphone);
        Assert.Equal(HttpStatusCode.NotFound, (await stuB.GetAsync($"{E}/offers?familyId={_t.FamA}")).StatusCode);

        // rewards: active products only for students
        var reward = await (await stu.GetAsync($"{E}/rewards/{pid}")).J();
        Assert.Equal("Gift", reward.GetProperty("nameEn").GetString()); Assert.Equal(30, reward.GetProperty("price").GetInt32());
        Assert.Equal(HttpStatusCode.NotFound, (await stu.GetAsync($"{E}/rewards/{hiddenId}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await stu.GetAsync($"{E}/rewards/{Guid.NewGuid()}")).StatusCode);

        // buy → paid order exposed as a redemption coupon
        var buy = new HttpRequestMessage(HttpMethod.Post, $"{Shop}/me/orders") { Content = JsonContent.Create(new { productId = pid, qty = 1 }) };
        buy.Headers.Add("Idempotency-Key", "legacy-redemption-1");
        var orderRes = await stu.SendAsync(buy);
        Assert.Equal(HttpStatusCode.Created, orderRes.StatusCode);
        var oid = (await orderRes.J()).GetProperty("order").GetProperty("id").GetGuid();

        var redemptions = await (await stu.GetAsync($"{E}/redemptions")).J();
        var redemption = redemptions.EnumerateArray().Single(x => x.GetProperty("id").GetGuid() == oid);
        var hex = oid.ToString("N").ToUpperInvariant();
        var expectedCode = $"SLB-{hex[..4]}-{hex[4..8]}";
        Assert.Equal(expectedCode, redemption.GetProperty("code").GetString());
        Assert.Equal(sid, redemption.GetProperty("studentId").GetGuid());
        Assert.Equal(pid, redemption.GetProperty("reward").GetProperty("id").GetGuid());
        Assert.Equal(24, redemption.GetProperty("reward").GetProperty("price").GetInt32()); // paid unit price

        var single = await stu.GetAsync($"{E}/redemptions/{oid}");
        Assert.Equal(HttpStatusCode.OK, single.StatusCode);
        Assert.Equal(expectedCode, (await single.J()).GetProperty("code").GetString());
        Assert.Equal(HttpStatusCode.NotFound, (await other.GetAsync($"{E}/redemptions/{oid}")).StatusCode);

        // cancelling the order removes the coupon
        Assert.Equal(HttpStatusCode.OK, (await stu.PostAsync($"{Shop}/me/orders/{oid}/cancel", null)).StatusCode);
        Assert.DoesNotContain((await (await stu.GetAsync($"{E}/redemptions")).J()).EnumerateArray(), x => x.GetProperty("id").GetGuid() == oid);
        Assert.Equal(HttpStatusCode.NotFound, (await stu.GetAsync($"{E}/redemptions/{oid}")).StatusCode);
    }
}
