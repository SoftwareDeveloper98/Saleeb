using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Saleeb.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class Phase0ConcurrencyAndAudit : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<byte[]>(
                name: "RowVersion",
                table: "AppSettings",
                type: "rowversion",
                rowVersion: true,
                nullable: false,
                defaultValue: new byte[0]);

            migrationBuilder.CreateIndex(
                name: "IX_CurrencyTransactions_RefId",
                table: "CurrencyTransactions",
                column: "RefId",
                unique: true,
                filter: "[Type] = 'refund' AND [IsDeleted] = 0 AND [RefId] IS NOT NULL");

            migrationBuilder.CreateIndex(
                name: "IX_AuditLogs_Entity_At",
                table: "AuditLogs",
                columns: new[] { "Entity", "At" });
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropIndex(
                name: "IX_CurrencyTransactions_RefId",
                table: "CurrencyTransactions");

            migrationBuilder.DropIndex(
                name: "IX_AuditLogs_Entity_At",
                table: "AuditLogs");

            migrationBuilder.DropColumn(
                name: "RowVersion",
                table: "AppSettings");
        }
    }
}
