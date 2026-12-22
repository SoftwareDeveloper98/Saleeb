using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Migrations;
using Saleeb.Infrastructure.Persistence;

#nullable disable

namespace Saleeb.Infrastructure.Persistence.Migrations;

[DbContext(typeof(AppDbContext))]
[Migration("20261221120000_ContentShareContentLookup")]
public partial class ContentShareContentLookup : Migration
{
    protected override void Up(MigrationBuilder migrationBuilder)
    {
        migrationBuilder.CreateIndex(
            name: "IX_ContentShares_ContentId",
            table: "ContentShares",
            column: "ContentId");
    }

    protected override void Down(MigrationBuilder migrationBuilder)
    {
        migrationBuilder.DropIndex(
            name: "IX_ContentShares_ContentId",
            table: "ContentShares");
    }
}
