using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Migrations;
using Saleeb.Infrastructure.Persistence;

#nullable disable

namespace Saleeb.Infrastructure.Persistence.Migrations;

[DbContext(typeof(AppDbContext))]
[Migration("20261221170000_NonStudentRegistrationData")]
public partial class NonStudentRegistrationData : Migration
{
    protected override void Up(MigrationBuilder migrationBuilder)
    {
        migrationBuilder.AddColumn<string>(name: "ServiceClass", table: "Users", type: "nvarchar(160)", maxLength: 160, nullable: true);
        migrationBuilder.AddColumn<string>(name: "ServiceClassYear", table: "Users", type: "nvarchar(80)", maxLength: 80, nullable: true);
        migrationBuilder.AddColumn<string>(name: "AddressBuilding", table: "Users", type: "nvarchar(80)", maxLength: 80, nullable: true);
        migrationBuilder.AddColumn<string>(name: "AddressStreet", table: "Users", type: "nvarchar(160)", maxLength: 160, nullable: true);
        migrationBuilder.AddColumn<string>(name: "AddressBranchesFrom", table: "Users", type: "nvarchar(250)", maxLength: 250, nullable: true);
        migrationBuilder.AddColumn<string>(name: "AddressLandmark", table: "Users", type: "nvarchar(250)", maxLength: 250, nullable: true);
        migrationBuilder.AddColumn<string>(name: "AddressFloor", table: "Users", type: "nvarchar(40)", maxLength: 40, nullable: true);
        migrationBuilder.AddColumn<string>(name: "AddressApartment", table: "Users", type: "nvarchar(40)", maxLength: 40, nullable: true);
    }

    protected override void Down(MigrationBuilder migrationBuilder)
    {
        migrationBuilder.DropColumn(name: "AddressApartment", table: "Users");
        migrationBuilder.DropColumn(name: "AddressFloor", table: "Users");
        migrationBuilder.DropColumn(name: "AddressLandmark", table: "Users");
        migrationBuilder.DropColumn(name: "AddressBranchesFrom", table: "Users");
        migrationBuilder.DropColumn(name: "AddressStreet", table: "Users");
        migrationBuilder.DropColumn(name: "AddressBuilding", table: "Users");
        migrationBuilder.DropColumn(name: "ServiceClassYear", table: "Users");
        migrationBuilder.DropColumn(name: "ServiceClass", table: "Users");
    }
}
