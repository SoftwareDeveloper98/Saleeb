using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Migrations;
using Saleeb.Infrastructure.Persistence;

#nullable disable

namespace Saleeb.Infrastructure.Persistence.Migrations;

[DbContext(typeof(AppDbContext))]
[Migration("20261222100000_HierarchicalStudentApprovals")]
public partial class HierarchicalStudentApprovals : Migration
{
    protected override void Up(MigrationBuilder migrationBuilder)
    {
        migrationBuilder.AddColumn<string>(name: "RegistrationRejectionReason", table: "Users", type: "nvarchar(500)", maxLength: 500, nullable: true);
        migrationBuilder.AddColumn<Guid>(name: "RegistrationReviewedBy", table: "Users", type: "uniqueidentifier", nullable: true);
        migrationBuilder.AddColumn<DateTime>(name: "RegistrationReviewedAt", table: "Users", type: "datetime2", nullable: true);

        migrationBuilder.CreateTable(
            name: "StageAssignments",
            columns: table => new
            {
                Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                StageId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                UserId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                From = table.Column<DateTime>(type: "datetime2", nullable: false),
                To = table.Column<DateTime>(type: "datetime2", nullable: true),
                CreatedAt = table.Column<DateTime>(type: "datetime2", nullable: false),
                CreatedBy = table.Column<Guid>(type: "uniqueidentifier", nullable: true),
                UpdatedAt = table.Column<DateTime>(type: "datetime2", nullable: true),
                UpdatedBy = table.Column<Guid>(type: "uniqueidentifier", nullable: true),
                IsDeleted = table.Column<bool>(type: "bit", nullable: false)
            },
            constraints: table =>
            {
                table.PrimaryKey("PK_StageAssignments", x => x.Id);
                table.ForeignKey("FK_StageAssignments_Stages_StageId", x => x.StageId, "Stages", "Id", onDelete: ReferentialAction.Restrict);
                table.ForeignKey("FK_StageAssignments_Users_UserId", x => x.UserId, "Users", "Id", onDelete: ReferentialAction.Restrict);
            });
        migrationBuilder.CreateIndex(name: "IX_StageAssignments_StageId_UserId", table: "StageAssignments", columns: new[] { "StageId", "UserId" });
        migrationBuilder.CreateIndex(name: "IX_StageAssignments_UserId", table: "StageAssignments", column: "UserId");
        migrationBuilder.CreateIndex(name: "IX_FamilyMembers_FamilyId", table: "FamilyMembers", column: "FamilyId", unique: true, filter: "[RoleInFamily] = 'secretary' AND [IsDeleted] = 0");
        migrationBuilder.CreateIndex(name: "IX_PointsTransactions_SourceId", table: "PointsTransactions", column: "SourceId", unique: true, filter: "[SourceType] = 'registration_bonus' AND [SourceId] IS NOT NULL");
    }

    protected override void Down(MigrationBuilder migrationBuilder)
    {
        migrationBuilder.DropIndex(name: "IX_PointsTransactions_SourceId", table: "PointsTransactions");
        migrationBuilder.DropIndex(name: "IX_FamilyMembers_FamilyId", table: "FamilyMembers");
        migrationBuilder.DropTable(name: "StageAssignments");
        migrationBuilder.DropColumn(name: "RegistrationRejectionReason", table: "Users");
        migrationBuilder.DropColumn(name: "RegistrationReviewedBy", table: "Users");
        migrationBuilder.DropColumn(name: "RegistrationReviewedAt", table: "Users");
    }
}
