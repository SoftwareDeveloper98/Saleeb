using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Migrations;
using Saleeb.Infrastructure.Persistence;

#nullable disable

namespace Saleeb.Infrastructure.Persistence.Migrations;

/// <summary>
/// Drops the filtered unique index on FamilyMembers.FamilyId. Exactly one active secretary per family is
/// enforced by the application services (which run the check in the same transaction and soft-delete the
/// previous secretary on replacement); the index also rejected legitimate history rows and direct imports.
/// </summary>
[DbContext(typeof(AppDbContext))]
[Migration("20261223110000_DropFamilyMemberSecretaryIndex")]
public partial class DropFamilyMemberSecretaryIndex : Migration
{
    protected override void Up(MigrationBuilder migrationBuilder)
    {
        migrationBuilder.DropIndex(name: "IX_FamilyMembers_FamilyId", table: "FamilyMembers");
    }

    protected override void Down(MigrationBuilder migrationBuilder)
    {
        migrationBuilder.CreateIndex(
            name: "IX_FamilyMembers_FamilyId",
            table: "FamilyMembers",
            column: "FamilyId",
            unique: true,
            filter: "[RoleInFamily] = 'secretary' AND [IsDeleted] = 0");
    }
}
