using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Migrations;
using Saleeb.Infrastructure.Persistence;

#nullable disable

namespace Saleeb.Infrastructure.Persistence.Migrations;

[DbContext(typeof(AppDbContext))]
[Migration("20261221160000_StudentRegistrationDetails")]
public partial class StudentRegistrationDetails : Migration
{
    protected override void Up(MigrationBuilder migrationBuilder)
    {
        migrationBuilder.AddColumn<bool>(
            name: "OutsideArea",
            table: "Users",
            type: "bit",
            nullable: false,
            defaultValue: false);

        migrationBuilder.AddColumn<string>(
            name: "RegistrationNotes",
            table: "Users",
            type: "nvarchar(500)",
            maxLength: 500,
            nullable: true);

        migrationBuilder.AddColumn<string>(
            name: "WhatsAppPhone",
            table: "Users",
            type: "nvarchar(32)",
            maxLength: 32,
            nullable: true);
    }

    protected override void Down(MigrationBuilder migrationBuilder)
    {
        migrationBuilder.DropColumn(name: "OutsideArea", table: "Users");
        migrationBuilder.DropColumn(name: "RegistrationNotes", table: "Users");
        migrationBuilder.DropColumn(name: "WhatsAppPhone", table: "Users");
    }
}
