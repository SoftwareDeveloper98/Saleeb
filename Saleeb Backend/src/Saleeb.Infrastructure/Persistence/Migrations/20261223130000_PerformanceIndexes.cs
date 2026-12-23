using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Saleeb.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class PerformanceIndexes : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropIndex(
                name: "IX_PointsTransactions_StudentId",
                table: "PointsTransactions");

            migrationBuilder.CreateIndex(
                name: "IX_PointsTransactions_FamilyId_CreatedAt",
                table: "PointsTransactions",
                columns: new[] { "FamilyId", "CreatedAt" });

            migrationBuilder.CreateIndex(
                name: "IX_PointsTransactions_StudentId_CreatedAt",
                table: "PointsTransactions",
                columns: new[] { "StudentId", "CreatedAt" });

            migrationBuilder.CreateIndex(
                name: "IX_Notifications_UserId_CreatedAt_Unread",
                table: "Notifications",
                columns: new[] { "UserId", "CreatedAt" },
                filter: "[ReadAt] IS NULL");

            migrationBuilder.CreateIndex(
                name: "IX_GroupAssignments_UserId_AssignmentRole_To",
                table: "GroupAssignments",
                columns: new[] { "UserId", "AssignmentRole", "To" });

            migrationBuilder.CreateIndex(
                name: "IX_FamilyMembers_FamilyId_RoleInFamily",
                table: "FamilyMembers",
                columns: new[] { "FamilyId", "RoleInFamily" });

            migrationBuilder.CreateIndex(
                name: "IX_AttendanceRecords_StudentId_Status",
                table: "AttendanceRecords",
                columns: new[] { "StudentId", "Status" });
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropIndex(
                name: "IX_PointsTransactions_FamilyId_CreatedAt",
                table: "PointsTransactions");

            migrationBuilder.DropIndex(
                name: "IX_PointsTransactions_StudentId_CreatedAt",
                table: "PointsTransactions");

            migrationBuilder.DropIndex(
                name: "IX_Notifications_UserId_CreatedAt_Unread",
                table: "Notifications");

            migrationBuilder.DropIndex(
                name: "IX_GroupAssignments_UserId_AssignmentRole_To",
                table: "GroupAssignments");

            migrationBuilder.DropIndex(
                name: "IX_FamilyMembers_FamilyId_RoleInFamily",
                table: "FamilyMembers");

            migrationBuilder.DropIndex(
                name: "IX_AttendanceRecords_StudentId_Status",
                table: "AttendanceRecords");

            migrationBuilder.CreateIndex(
                name: "IX_PointsTransactions_StudentId",
                table: "PointsTransactions",
                column: "StudentId");
        }
    }
}
