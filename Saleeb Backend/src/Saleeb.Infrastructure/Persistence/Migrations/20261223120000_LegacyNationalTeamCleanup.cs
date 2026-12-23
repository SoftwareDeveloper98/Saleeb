using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Migrations;
using Saleeb.Infrastructure.Persistence;

#nullable disable

namespace Saleeb.Infrastructure.Persistence.Migrations;

/// <summary>
/// Registration only accepts clubs, so the legacy national-team rows are no longer presented as
/// choices. Retain the rows for existing references but leave a single active legacy national team
/// (Egypt) and hide the rest from normal queries, matching FootballTeamCatalogSeed.
/// </summary>
[DbContext(typeof(AppDbContext))]
[Migration("20261223120000_LegacyNationalTeamCleanup")]
public partial class LegacyNationalTeamCleanup : Migration
{
    protected override void Up(MigrationBuilder migrationBuilder)
    {
        migrationBuilder.Sql(
            "UPDATE [FootballTeams] SET [IsDeleted] = 1 " +
            "WHERE [Kind] = N'national_team' AND [IsDeleted] = 0 " +
            "AND [Id] <> 'F6A2827F-0386-5B53-8077-F15E234FAC87';");
    }

    protected override void Down(MigrationBuilder migrationBuilder)
    {
        migrationBuilder.Sql(
            "UPDATE [FootballTeams] SET [IsDeleted] = 0 " +
            "WHERE [Kind] = N'national_team' AND [IsDeleted] = 1;");
    }
}
