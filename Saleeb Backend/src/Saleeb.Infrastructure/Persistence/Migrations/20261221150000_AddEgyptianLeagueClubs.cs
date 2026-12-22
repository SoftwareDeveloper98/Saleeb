using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Migrations;
using Saleeb.Infrastructure.Persistence;

#nullable disable

namespace Saleeb.Infrastructure.Persistence.Migrations;

[DbContext(typeof(AppDbContext))]
[Migration("20261221150000_AddEgyptianLeagueClubs")]
public partial class AddEgyptianLeagueClubs : Migration
{
    protected override void Up(MigrationBuilder migrationBuilder)
    {
        // The earlier catalog migration reads the bundled JSON at runtime. On a fresh install
        // it may already have inserted these rows, so make this upgrade safe in either case.
        migrationBuilder.Sql("""
            IF NOT EXISTS (SELECT 1 FROM [FootballTeams] WHERE [Id] = '4b4c8f76-19d2-5a12-8680-b6dff61b037c')
                INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
                VALUES ('4b4c8f76-19d2-5a12-8680-b6dff61b037c', 'egyptian', 'club', 'Abu Qir Fertilizers', 'Egypt', '2026-12-21T00:00:00', NULL, NULL, NULL, 0);
            IF NOT EXISTS (SELECT 1 FROM [FootballTeams] WHERE [Id] = '7671a1dc-d203-5cc9-b7e6-62b97e24e815')
                INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
                VALUES ('7671a1dc-d203-5cc9-b7e6-62b97e24e815', 'egyptian', 'club', 'Asyut Petroleum', 'Egypt', '2026-12-21T00:00:00', NULL, NULL, NULL, 0);
            IF NOT EXISTS (SELECT 1 FROM [FootballTeams] WHERE [Id] = '985ad48f-e821-5462-af7d-9f1e191f4200')
                INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
                VALUES ('985ad48f-e821-5462-af7d-9f1e191f4200', 'egyptian', 'club', 'Eastern Company', 'Egypt', '2026-12-21T00:00:00', NULL, NULL, NULL, 0);
            IF NOT EXISTS (SELECT 1 FROM [FootballTeams] WHERE [Id] = 'edf4e62a-f6c9-53af-9730-5d6dbdb3180e')
                INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
                VALUES ('edf4e62a-f6c9-53af-9730-5d6dbdb3180e', 'egyptian', 'club', 'El Qanah SC', 'Egypt', '2026-12-21T00:00:00', NULL, NULL, NULL, 0);
            IF NOT EXISTS (SELECT 1 FROM [FootballTeams] WHERE [Id] = '92da41f8-cc51-5eba-97d3-4d39dc2a682e')
                INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
                VALUES ('92da41f8-cc51-5eba-97d3-4d39dc2a682e', 'egyptian', 'club', 'El Mansoura SC', 'Egypt', '2026-12-21T00:00:00', NULL, NULL, NULL, 0);
            IF NOT EXISTS (SELECT 1 FROM [FootballTeams] WHERE [Id] = '9c28c8fa-a192-5839-92bc-2bc24b8b84d8')
                INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
                VALUES ('9c28c8fa-a192-5839-92bc-2bc24b8b84d8', 'egyptian', 'club', 'El Olympi', 'Egypt', '2026-12-21T00:00:00', NULL, NULL, NULL, 0);
            IF NOT EXISTS (SELECT 1 FROM [FootballTeams] WHERE [Id] = 'ed489110-e4ba-5de5-a902-de7e95ea66cc')
                INSERT INTO [FootballTeams] ([Id], [Category], [Kind], [Name], [Country], [CreatedAt], [CreatedBy], [UpdatedAt], [UpdatedBy], [IsDeleted])
                VALUES ('ed489110-e4ba-5de5-a902-de7e95ea66cc', 'egyptian', 'club', 'Tersana SC', 'Egypt', '2026-12-21T00:00:00', NULL, NULL, NULL, 0);
            """);
    }

    protected override void Down(MigrationBuilder migrationBuilder)
    {
        // Keep catalog rows on rollback: an earlier migration may have seeded them directly,
        // and user profiles may already reference these choices.
    }
}
