using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using Saleeb.Infrastructure.Persistence;

namespace Saleeb;

/// <summary>One unique catalog per fixture. Never use the development or configured catalog.</summary>
internal sealed class SqlServerTestDatabase : IDisposable
{
    public string ConnectionString { get; }

    public SqlServerTestDatabase()
    {
        var server = Environment.GetEnvironmentVariable("saleeb_TEST_SQLSERVER");
        if (string.IsNullOrWhiteSpace(server))
        {
            if (!OperatingSystem.IsWindows())
                throw new InvalidOperationException("Set saleeb_TEST_SQLSERVER to a dedicated SQL Server test instance.");
            server = @"Server=(localdb)\MSSQLLocalDB;Integrated Security=True;TrustServerCertificate=True";
        }

        var settings = new SqlConnectionStringBuilder(server);
        if (!string.IsNullOrEmpty(settings.AttachDBFilename))
            throw new InvalidOperationException("Test databases cannot attach an existing file.");
        settings.InitialCatalog = $"saleebTest_{Guid.NewGuid():N}";
        ConnectionString = settings.ConnectionString;
    }

    public void Dispose()
    {
        // This immutable connection always targets only the random catalog owned by this fixture.
        using var db = new AppDbContext(new DbContextOptionsBuilder<AppDbContext>()
            .UseSqlServer(ConnectionString).Options);
        db.Database.EnsureDeleted();
    }
}
