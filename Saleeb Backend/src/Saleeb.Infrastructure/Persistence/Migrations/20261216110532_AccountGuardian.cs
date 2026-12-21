using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Saleeb.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class AccountGuardian : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<string>(
                name: "GuardianName",
                table: "Users",
                type: "nvarchar(max)",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "GuardianPhone",
                table: "Users",
                type: "nvarchar(max)",
                nullable: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "GuardianName",
                table: "Users");

            migrationBuilder.DropColumn(
                name: "GuardianPhone",
                table: "Users");
        }
    }
}
