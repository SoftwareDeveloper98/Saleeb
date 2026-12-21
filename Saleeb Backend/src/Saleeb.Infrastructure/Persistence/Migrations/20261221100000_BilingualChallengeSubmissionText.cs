using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Migrations;
using Saleeb.Infrastructure.Persistence;

#nullable disable

namespace Saleeb.Infrastructure.Persistence.Migrations;

[DbContext(typeof(AppDbContext))]
[Migration("20261221100000_BilingualChallengeSubmissionText")]
public partial class BilingualChallengeSubmissionText : Migration
{
    protected override void Up(MigrationBuilder migrationBuilder) =>
        migrationBuilder.AddColumn<string>(
            name: "TextEn",
            table: "ChallengeSubmissions",
            type: "nvarchar(max)",
            nullable: true);

    protected override void Down(MigrationBuilder migrationBuilder) =>
        migrationBuilder.DropColumn(name: "TextEn", table: "ChallengeSubmissions");
}
