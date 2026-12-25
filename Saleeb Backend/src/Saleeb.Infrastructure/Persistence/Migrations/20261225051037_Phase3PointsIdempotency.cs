using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Saleeb.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class Phase3PointsIdempotency : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<string>(
                name: "IdempotencyKey",
                table: "PointsTransactions",
                type: "nvarchar(200)",
                maxLength: 200,
                nullable: false,
                defaultValue: "");

            migrationBuilder.CreateIndex(
                name: "IX_PointsTransactions_IdempotencyKey",
                table: "PointsTransactions",
                column: "IdempotencyKey",
                unique: true,
                filter: "[IdempotencyKey] <> ''");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropIndex(
                name: "IX_PointsTransactions_IdempotencyKey",
                table: "PointsTransactions");

            migrationBuilder.DropColumn(
                name: "IdempotencyKey",
                table: "PointsTransactions");
        }
    }
}
