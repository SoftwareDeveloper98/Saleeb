using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.Extensions.DependencyInjection;
using Saleeb.Infrastructure.Persistence;
using Saleeb.Domain;
using Saleeb.Application.Abstractions;
using Saleeb.Infrastructure.Security;

namespace Saleeb.IntegrationTests;

/// <summary>Boots the real API against a throw-away SQLite file and seeds two families with known users.</summary>
[CollectionDefinition("api")] public sealed class ApiCollection : ICollectionFixture<TestApp> { }

public sealed class TestApp : IDisposable
{
    public const string Pw = "Passw0rd!x";
    public readonly string DbFile = Path.Combine(Path.GetTempPath(), $"saleeb-test-{Guid.NewGuid():N}.db");
    public WebApplicationFactory<Program> Factory { get; }
    public Guid FamA, FamB, StageA, StageB, GroupA1, GroupA2, GroupB1;
    public Guid Admin, SecA, ServA1, ServA2, StuA1, StuA1b, StuA2, SecB, StuB1;
    public static readonly JsonSerializerOptions Json = new(JsonSerializerDefaults.Web);

    public TestApp()
    {
        void Env(string k, string v) => Environment.SetEnvironmentVariable(k, v);
        Env("ASPNETCORE_ENVIRONMENT", "Development");
        // Default: throw-away SQLite file. Set saleeb_TEST_SQLSERVER to a SQL Server connection string (without Database=) to run the same suite
        // against real SQL Server: each run migrates a fresh database "saleebTest_<guid>" with the real EF migrations.
        var sqlServer = Environment.GetEnvironmentVariable("saleeb_TEST_SQLSERVER");
        if (string.IsNullOrWhiteSpace(sqlServer)) { Env("ConnectionStrings__Default", $"Data Source={DbFile}"); Env("Database__Provider", "Sqlite"); }
        else { Env("ConnectionStrings__Default", sqlServer.TrimEnd(';') + $";Database=saleebTest_{Guid.NewGuid():N}"); Env("Database__Provider", "SqlServer"); }
        Env("Database__ApplyMigrationsOnStartup", "true");
        Env("Jwt__SigningKey", "test-signing-key-test-signing-key-0123456789");
        Env("RateLimit__AuthPerMinute", "100000"); Env("RateLimit__WritePerMinute", "100000");
        Env("Seed__AdminPhone", "01000000000"); Env("Seed__AdminNationalId", "30000000000001"); Env("Seed__AdminPassword", Pw); Env("Seed__DemoData", "false");
        Env("Storage__Path", Path.Combine(Path.GetTempPath(), "saleeb-test-storage"));
        Env("SportsResults__ApiFootball__ApiKey", ""); // integration tests never call the external sports provider
        // Merged Scripture module (Backend 2): deterministic edition metadata and one configured Agpeya hour.
        Env("Scripture__DefaultEdition", "TEST");
        Env("Scripture__Books__JHN__NameAr", "يوحنا");
        Env("Scripture__Books__JHN__NameEn", "John");
        Env("Scripture__Books__JHN__Order", "43");
        Env("Scripture__Books__JHN__IsOldTestament", "false");
        Env("Agpeya__Hours__prime__Source", "Agpeya (test)");
        Env("Agpeya__Hours__prime__Sections__0__Title", "Introduction");
        Env("Agpeya__Hours__prime__Sections__0__Paragraphs__0", "Paragraph one.");
        Env("Agpeya__Hours__prime__Sections__0__Paragraphs__1", "Paragraph two.");
        Factory = new WebApplicationFactory<Program>();
        using var scope = Factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
        var pw = scope.ServiceProvider.GetRequiredService<IPasswordService>();
        var hash = pw.Hash(Pw);
        Admin = db.Users.Single(u => u.Role == Roles.Admin).Id;
        var testNationalId = 2;
        Guid U(string role, string name, string phone) { var u = new User { Role = role, FullName = name, DisplayName = name, Phone = phone, NationalId = "3" + (testNationalId++).ToString("D13"), PasswordHash = hash }; db.Users.Add(u); return u.Id; }
        var famA = new Family { Name = "Family A" }; var famB = new Family { Name = "Family B" }; db.Families.AddRange(famA, famB); FamA = famA.Id; FamB = famB.Id;
        var sa = new Stage { FamilyId = FamA, Name = "Stage A" }; var sb = new Stage { FamilyId = FamB, Name = "Stage B" }; db.Stages.AddRange(sa, sb); StageA = sa.Id; StageB = sb.Id;
        var a1 = new Group { FamilyId = FamA, StageId = StageA, Name = "A1" }; var a2 = new Group { FamilyId = FamA, StageId = StageA, Name = "A2" }; var b1 = new Group { FamilyId = FamB, StageId = StageB, Name = "B1" };
        db.Groups.AddRange(a1, a2, b1); GroupA1 = a1.Id; GroupA2 = a2.Id; GroupB1 = b1.Id;
        SecA = U(Roles.Secretary, "Sec A", "0101"); ServA1 = U(Roles.Servant, "Serv A1", "0102"); ServA2 = U(Roles.Servant, "Serv A2", "0103");
        StuA1 = U(Roles.Student, "Stu A1", "0111"); StuA1b = U(Roles.Student, "Stu A1b", "0112"); StuA2 = U(Roles.Student, "Stu A2", "0113");
        SecB = U(Roles.Secretary, "Sec B", "0201"); StuB1 = U(Roles.Student, "Stu B1", "0211");
        void Member(Guid f, Guid u, string r) => db.FamilyMembers.Add(new FamilyMember { FamilyId = f, UserId = u, RoleInFamily = r });
        Member(FamA, SecA, Roles.Secretary); Member(FamA, ServA1, Roles.Servant); Member(FamA, ServA2, Roles.Servant);
        Member(FamA, StuA1, Roles.Student); Member(FamA, StuA1b, Roles.Student); Member(FamA, StuA2, Roles.Student);
        Member(FamB, SecB, Roles.Secretary); Member(FamB, StuB1, Roles.Student);
        void Assign(Guid g, Guid u, string r) => db.GroupAssignments.Add(new GroupAssignment { GroupId = g, UserId = u, AssignmentRole = r });
        Assign(GroupA1, ServA1, "servant"); Assign(GroupA2, ServA2, "servant");
        Assign(GroupA1, StuA1, "student"); Assign(GroupA1, StuA1b, "student"); Assign(GroupA2, StuA2, "student"); Assign(GroupB1, StuB1, "student");
        db.SaveChanges();
    }

    public static readonly Dictionary<Guid, string> Phones = new();
    public string PhoneOf(Guid id) { using var s = Factory.Services.CreateScope(); return s.ServiceProvider.GetRequiredService<AppDbContext>().Users.Single(u => u.Id == id).Phone!; }
    public string NationalIdOf(Guid id) { using var s = Factory.Services.CreateScope(); return s.ServiceProvider.GetRequiredService<AppDbContext>().Users.Single(u => u.Id == id).NationalId!; }
    private string NationalIdForPhone(string phone) { using var s = Factory.Services.CreateScope(); return s.ServiceProvider.GetRequiredService<AppDbContext>().Users.Single(u => u.Phone == phone).NationalId!; }

    public HttpClient Anonymous() => Factory.CreateClient();

    public async Task<HttpClient> ClientAsync(Guid? userId = null, string? phone = null)
    {
        var c = Factory.CreateClient();
        var id = userId.HasValue ? NationalIdOf(userId.Value) : phone != null ? NationalIdForPhone(phone) : "30000000000001";
        var r = await c.PostAsJsonAsync("/api/v1/auth/login", new { nationalId = id, password = Pw });
        r.EnsureSuccessStatusCode();
        var j = await r.Content.ReadFromJsonAsync<JsonElement>();
        c.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", j.GetProperty("accessToken").GetString());
        return c;
    }

    int _n;
    /// <summary>Creates a fresh user (own phone) so tests never share mutable state.</summary>
    public (Guid Id, string Phone) NewUser(string role, Guid? family = null, Guid? group = null)
    {
        using var scope = Factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<AppDbContext>(); var pw = scope.ServiceProvider.GetRequiredService<IPasswordService>();
        var phone = "09" + (1000000 + Interlocked.Increment(ref _n)).ToString();
        var u = new User { Role = role, FullName = "T " + phone, DisplayName = "T " + phone, Phone = phone, NationalId = "399" + Interlocked.Increment(ref _n).ToString("D11"), PasswordHash = pw.Hash(Pw) }; db.Users.Add(u);
        if (family.HasValue) db.FamilyMembers.Add(new FamilyMember { FamilyId = family.Value, UserId = u.Id, RoleInFamily = role });
        if (group.HasValue) db.GroupAssignments.Add(new GroupAssignment { GroupId = group.Value, UserId = u.Id, AssignmentRole = role == Roles.Student ? "student" : "servant" });
        db.SaveChanges(); return (u.Id, phone);
    }

    public void Dispose() { Factory.Dispose(); try { File.Delete(DbFile); } catch { } }
}

public static class Ext
{
    public static async Task<JsonElement> J(this HttpResponseMessage r) => await r.Content.ReadFromJsonAsync<JsonElement>();
}
