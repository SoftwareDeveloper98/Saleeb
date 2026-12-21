using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Saleeb.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class ShopOffersRich : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropCheckConstraint(
                name: "CK_ShopOffers_Discount",
                table: "ShopOffers");

            migrationBuilder.AddColumn<Guid>(
                name: "OfferId",
                table: "ShopOrders",
                type: "uniqueidentifier",
                nullable: true);

            migrationBuilder.AlterColumn<Guid>(
                name: "ProductId",
                table: "ShopOffers",
                type: "uniqueidentifier",
                nullable: true,
                oldClrType: typeof(Guid),
                oldType: "uniqueidentifier");

            migrationBuilder.AddColumn<Guid>(
                name: "CategoryId",
                table: "ShopOffers",
                type: "uniqueidentifier",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "DescAr",
                table: "ShopOffers",
                type: "nvarchar(1000)",
                maxLength: 1000,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "DescEn",
                table: "ShopOffers",
                type: "nvarchar(1000)",
                maxLength: 1000,
                nullable: true);

            migrationBuilder.AddColumn<int>(
                name: "DiscountedPrice",
                table: "ShopOffers",
                type: "int",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "GradeIdsJson",
                table: "ShopOffers",
                type: "nvarchar(max)",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "Image",
                table: "ShopOffers",
                type: "nvarchar(500)",
                maxLength: 500,
                nullable: true);

            migrationBuilder.AddColumn<int>(
                name: "Limit",
                table: "ShopOffers",
                type: "int",
                nullable: true);

            migrationBuilder.AddColumn<int>(
                name: "MaxPerUser",
                table: "ShopOffers",
                type: "int",
                nullable: true);

            migrationBuilder.AddColumn<bool>(
                name: "ShowOnDashboard",
                table: "ShopOffers",
                type: "bit",
                nullable: false,
                defaultValue: false);

            migrationBuilder.AddColumn<int>(
                name: "Sold",
                table: "ShopOffers",
                type: "int",
                nullable: false,
                defaultValue: 0);

            migrationBuilder.AddColumn<string>(
                name: "Stored",
                table: "ShopOffers",
                type: "nvarchar(12)",
                maxLength: 12,
                nullable: false,
                defaultValue: "");

            migrationBuilder.AddColumn<string>(
                name: "TitleAr",
                table: "ShopOffers",
                type: "nvarchar(200)",
                maxLength: 200,
                nullable: false,
                defaultValue: "");

            migrationBuilder.AddColumn<string>(
                name: "TitleEn",
                table: "ShopOffers",
                type: "nvarchar(200)",
                maxLength: 200,
                nullable: false,
                defaultValue: "");

            migrationBuilder.CreateIndex(
                name: "IX_ShopOffers_FamilyId_CategoryId",
                table: "ShopOffers",
                columns: new[] { "FamilyId", "CategoryId" });

            migrationBuilder.AddCheckConstraint(
                name: "CK_ShopOffers_Discount",
                table: "ShopOffers",
                sql: "[DiscountPercent] BETWEEN 0 AND 100");

            // existing offers keep their meaning: published -> active, otherwise draft.
            // Wrapped in EXEC so SQL scripts (where the ADD COLUMN and this update share
            // one batch) defer name resolution until the column exists.
            migrationBuilder.Sql("EXEC(N'UPDATE [ShopOffers] SET [Stored] = CASE WHEN [Published] = 1 THEN ''active'' ELSE ''draft'' END WHERE LEN([Stored]) = 0')");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropIndex(
                name: "IX_ShopOffers_FamilyId_CategoryId",
                table: "ShopOffers");

            migrationBuilder.DropCheckConstraint(
                name: "CK_ShopOffers_Discount",
                table: "ShopOffers");

            migrationBuilder.DropColumn(
                name: "OfferId",
                table: "ShopOrders");

            migrationBuilder.DropColumn(
                name: "CategoryId",
                table: "ShopOffers");

            migrationBuilder.DropColumn(
                name: "DescAr",
                table: "ShopOffers");

            migrationBuilder.DropColumn(
                name: "DescEn",
                table: "ShopOffers");

            migrationBuilder.DropColumn(
                name: "DiscountedPrice",
                table: "ShopOffers");

            migrationBuilder.DropColumn(
                name: "GradeIdsJson",
                table: "ShopOffers");

            migrationBuilder.DropColumn(
                name: "Image",
                table: "ShopOffers");

            migrationBuilder.DropColumn(
                name: "Limit",
                table: "ShopOffers");

            migrationBuilder.DropColumn(
                name: "MaxPerUser",
                table: "ShopOffers");

            migrationBuilder.DropColumn(
                name: "ShowOnDashboard",
                table: "ShopOffers");

            migrationBuilder.DropColumn(
                name: "Sold",
                table: "ShopOffers");

            migrationBuilder.DropColumn(
                name: "Stored",
                table: "ShopOffers");

            migrationBuilder.DropColumn(
                name: "TitleAr",
                table: "ShopOffers");

            migrationBuilder.DropColumn(
                name: "TitleEn",
                table: "ShopOffers");

            migrationBuilder.AlterColumn<Guid>(
                name: "ProductId",
                table: "ShopOffers",
                type: "uniqueidentifier",
                nullable: false,
                defaultValue: new Guid("00000000-0000-0000-0000-000000000000"),
                oldClrType: typeof(Guid),
                oldType: "uniqueidentifier",
                oldNullable: true);

            migrationBuilder.AddCheckConstraint(
                name: "CK_ShopOffers_Discount",
                table: "ShopOffers",
                sql: "[DiscountPercent] BETWEEN 1 AND 100");
        }
    }
}
