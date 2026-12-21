using Microsoft.Data.Sqlite;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Diagnostics.HealthChecks;
using Microsoft.Extensions.Options;
using Saleeb.Api.Common;

namespace Saleeb.UnitTests;

public class AuditStampingTests
{
    private sealed class FakeUser : ICurrentUser
    {
        private readonly Guid _id;
        public FakeUser(Guid id, bool authenticated) { _id = id; IsAuthenticated = authenticated; }
        public Guid UserId => IsAuthenticated ? _id : throw new InvalidOperationException("Anonymous users have no id.");
        public string Role => Roles.Admin;
        public bool IsAuthenticated { get; }
    }

    private static (SqliteConnection Connection, AppDbContext Db) NewDb(ICurrentUser? user = null)
    {
        var connection = new SqliteConnection("Data Source=:memory:");
        connection.Open();
        var options = new DbContextOptionsBuilder<AppDbContext>().UseSqlite(connection).Options;
        var db = user == null ? new AppDbContext(options) : new AppDbContext(options, user);
        db.Database.EnsureCreated();
        return (connection, db);
    }

    [Fact]
    public async Task Added_entity_gets_created_by_from_the_authenticated_user()
    {
        var actor = Guid.NewGuid();
        var (connection, db) = NewDb(new FakeUser(actor, authenticated: true));
        using var _ = connection; using var __ = db;
        var family = new Family { Name = "Stamped" };
        db.Families.Add(family);
        await db.SaveChangesAsync();
        Assert.Equal(actor, family.CreatedBy);
        Assert.Null(family.UpdatedBy);
    }

    [Fact]
    public async Task Explicit_created_by_is_not_overwritten()
    {
        var actor = Guid.NewGuid();
        var explicitCreator = Guid.NewGuid();
        var (connection, db) = NewDb(new FakeUser(actor, authenticated: true));
        using var _ = connection; using var __ = db;
        var family = new Family { Name = "Explicit", CreatedBy = explicitCreator };
        db.Families.Add(family);
        await db.SaveChangesAsync();
        Assert.Equal(explicitCreator, family.CreatedBy);
    }

    [Fact]
    public async Task Anonymous_or_missing_user_never_stamps_and_never_reads_the_user_id()
    {
        var anonymous = new FakeUser(Guid.NewGuid(), authenticated: false);
        var (c1, db1) = NewDb(anonymous);
        var (c2, db2) = NewDb();
        using var _ = c1; using var __ = db1; using var ___ = c2; using var ____ = db2;
        var a = new Family { Name = "Anon" };
        var b = new Family { Name = "NoUser" };
        db1.Families.Add(a); db2.Families.Add(b);
        await db1.SaveChangesAsync(); await db2.SaveChangesAsync();
        Assert.Null(a.CreatedBy); Assert.Null(b.CreatedBy);
    }

    [Fact]
    public async Task Modified_entity_gets_updated_at_and_updated_by()
    {
        var actor = Guid.NewGuid();
        var (connection, db) = NewDb(new FakeUser(actor, authenticated: true));
        using var _ = connection; using var __ = db;
        var family = new Family { Name = "Before" };
        db.Families.Add(family);
        await db.SaveChangesAsync();
        Assert.Null(family.UpdatedAt);
        family.Name = "After";
        await db.SaveChangesAsync();
        Assert.Equal(actor, family.UpdatedBy);
        Assert.NotNull(family.UpdatedAt);
        Assert.True(family.UpdatedAt > new DateTime(2025, 1, 1, 0, 0, 0, DateTimeKind.Utc));
    }

    [Fact]
    public async Task Explicit_updated_by_is_preserved_while_updated_at_is_still_stamped()
    {
        var actor = Guid.NewGuid();
        var explicitEditor = Guid.NewGuid();
        var (connection, db) = NewDb(new FakeUser(actor, authenticated: true));
        using var _ = connection; using var __ = db;
        var family = new Family { Name = "Before" };
        db.Families.Add(family);
        await db.SaveChangesAsync();
        family.Name = "After";
        family.UpdatedBy = explicitEditor;
        await db.SaveChangesAsync();
        Assert.Equal(explicitEditor, family.UpdatedBy);
        Assert.NotNull(family.UpdatedAt);
    }

    [Fact]
    public async Task Anonymous_modification_keeps_updated_by_but_still_stamps_updated_at()
    {
        var explicitEditor = Guid.NewGuid();
        var (connection, db) = NewDb(new FakeUser(Guid.NewGuid(), authenticated: false));
        using var _ = connection; using var __ = db;
        var family = new Family { Name = "Before", UpdatedBy = explicitEditor };
        db.Families.Add(family);
        await db.SaveChangesAsync();
        family.Name = "After";
        await db.SaveChangesAsync();
        Assert.Equal(explicitEditor, family.UpdatedBy);
        Assert.NotNull(family.UpdatedAt);
    }
}

public class StorageWritableHealthCheckTests
{
    private static StorageWritableHealthCheck Check(string path) => new(Options.Create(new StorageOptions { Path = path }));

    [Fact]
    public async Task Healthy_when_the_directory_can_be_created_and_written()
    {
        var dir = Path.Combine(Path.GetTempPath(), "saleeb-health-" + Guid.NewGuid().ToString("N"));
        try
        {
            var result = await Check(dir).CheckHealthAsync(new HealthCheckContext());
            Assert.Equal(HealthStatus.Healthy, result.Status);
            Assert.True(Directory.Exists(dir));
            Assert.Empty(Directory.GetFiles(dir)); // probe file is cleaned up
        }
        finally { if (Directory.Exists(dir)) Directory.Delete(dir, true); }
    }

    [Fact]
    public async Task Unhealthy_when_the_path_is_an_existing_file()
    {
        var file = Path.Combine(Path.GetTempPath(), "saleeb-health-" + Guid.NewGuid().ToString("N") + ".tmp");
        await File.WriteAllTextAsync(file, "not a folder");
        try
        {
            var result = await Check(file).CheckHealthAsync(new HealthCheckContext());
            Assert.Equal(HealthStatus.Unhealthy, result.Status);
            Assert.Contains("file", result.Description, StringComparison.OrdinalIgnoreCase);
        }
        finally { File.Delete(file); }
    }
}

public class JwtProblemTests
{
    [Fact]
    public void Missing_failure_is_unauthorized()
    {
        var (code, title, www) = JwtProblem.Describe(null);
        Assert.Equal("unauthorized", code);
        Assert.False(string.IsNullOrWhiteSpace(title));
        Assert.Equal("Bearer", www);
    }

    [Fact]
    public void Expired_token_is_reported_even_when_wrapped()
    {
        var expired = new Microsoft.IdentityModel.Tokens.SecurityTokenExpiredException();
        Assert.Equal("token_expired", JwtProblem.Describe(expired).Code);
        Assert.Equal("token_expired", JwtProblem.Describe(new AggregateException(expired)).Code);
        Assert.Equal("token_expired", JwtProblem.Describe(new InvalidOperationException("outer", expired)).Code);
    }

    [Fact]
    public void Other_failures_are_invalid_token()
    {
        var (code, _, www) = JwtProblem.Describe(new InvalidOperationException("bad signature"));
        Assert.Equal("invalid_token", code);
        Assert.Contains("invalid_token", www);
    }
}
