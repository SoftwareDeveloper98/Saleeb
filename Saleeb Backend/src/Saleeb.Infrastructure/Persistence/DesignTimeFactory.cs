using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Design;

namespace Saleeb.Infrastructure.Persistence;

/// <summary>Used only by `dotnet ef` (migrations). The connection string is a placeholder; nothing connects at design time. Override with the ConnectionStrings__Default env var when running `dotnet ef database update`.</summary>
public sealed class DesignTimeFactory : IDesignTimeDbContextFactory<AppDbContext>
{
    public AppDbContext CreateDbContext(string[] args)
    {
        var cs = Environment.GetEnvironmentVariable("ConnectionStrings__Default") ?? "Server=(local);Database=Saleeb;Trusted_Connection=True;TrustServerCertificate=True";
        var o = new DbContextOptionsBuilder<AppDbContext>().UseSqlServer(cs).Options;
        return new AppDbContext(o);
    }
}
