using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Saleeb.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class WheelRecordsPolymorphicKey : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_WheelSpins_LuckyWheels_WheelId",
                table: "WheelSpins");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddForeignKey(
                name: "FK_WheelSpins_LuckyWheels_WheelId",
                table: "WheelSpins",
                column: "WheelId",
                principalTable: "LuckyWheels",
                principalColumn: "Id",
                onDelete: ReferentialAction.Restrict);
        }
    }
}
