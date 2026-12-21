using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Saleeb.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class BilingualAndNationalId : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<string>(
                name: "BioEn",
                table: "Users",
                type: "nvarchar(500)",
                maxLength: 500,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "ConfessionChurchEn",
                table: "Users",
                type: "nvarchar(200)",
                maxLength: 200,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "ConfessionFatherEn",
                table: "Users",
                type: "nvarchar(200)",
                maxLength: 200,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "NameEn",
                table: "Stages",
                type: "nvarchar(200)",
                maxLength: 200,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "DescriptionEn",
                table: "ShopProducts",
                type: "nvarchar(max)",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "NoteEn",
                table: "ShopOrders",
                type: "nvarchar(500)",
                maxLength: 500,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "TextEn",
                table: "Posts",
                type: "nvarchar(4000)",
                maxLength: 4000,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "ReasonEn",
                table: "PointsTransactions",
                type: "nvarchar(300)",
                maxLength: 300,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "BodyEn",
                table: "Notifications",
                type: "nvarchar(max)",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "TitleEn",
                table: "Notifications",
                type: "nvarchar(200)",
                maxLength: 200,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "NameEn",
                table: "Groups",
                type: "nvarchar(200)",
                maxLength: 200,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "DescriptionEn",
                table: "Families",
                type: "nvarchar(2000)",
                maxLength: 2000,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "NameEn",
                table: "Families",
                type: "nvarchar(200)",
                maxLength: 200,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "TaglineEn",
                table: "Families",
                type: "nvarchar(300)",
                maxLength: 300,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "DescriptionEn",
                table: "Events",
                type: "nvarchar(2000)",
                maxLength: 2000,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "LocationEn",
                table: "Events",
                type: "nvarchar(300)",
                maxLength: 300,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "TitleEn",
                table: "Events",
                type: "nvarchar(200)",
                maxLength: 200,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "NoteEn",
                table: "CurrencyTransactions",
                type: "nvarchar(500)",
                maxLength: 500,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "TitleEn",
                table: "Conversations",
                type: "nvarchar(200)",
                maxLength: 200,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "ReasonEn",
                table: "ContentReports",
                type: "nvarchar(500)",
                maxLength: 500,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "NameEn",
                table: "Churches",
                type: "nvarchar(200)",
                maxLength: 200,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "TextEn",
                table: "ChatMessages",
                type: "nvarchar(2000)",
                maxLength: 2000,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "TitleEn",
                table: "AttendanceSessions",
                type: "nvarchar(200)",
                maxLength: 200,
                nullable: true);

            migrationBuilder.CreateIndex(
                name: "IX_Users_NationalId",
                table: "Users",
                column: "NationalId",
                unique: true,
                filter: "[NationalId] IS NOT NULL AND [IsDeleted] = 0");

            // Existing accounts get a unique 14-digit National ID so National-ID login works after the upgrade.
            if (ActiveProvider == "Microsoft.EntityFrameworkCore.SqlServer")
            {
                migrationBuilder.Sql("""
                    WITH numbered AS (
                        SELECT Id, ROW_NUMBER() OVER (ORDER BY Id) AS rn
                        FROM Users
                        WHERE NationalId IS NULL
                    )
                    UPDATE u
                    SET NationalId = '3' + RIGHT('0000000000000' + CAST(n.rn AS VARCHAR(13)), 13)
                    FROM Users u
                    INNER JOIN numbered n ON n.Id = u.Id;
                    """);
            }
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropIndex(
                name: "IX_Users_NationalId",
                table: "Users");

            migrationBuilder.DropColumn(
                name: "BioEn",
                table: "Users");

            migrationBuilder.DropColumn(
                name: "ConfessionChurchEn",
                table: "Users");

            migrationBuilder.DropColumn(
                name: "ConfessionFatherEn",
                table: "Users");

            migrationBuilder.DropColumn(
                name: "NameEn",
                table: "Stages");

            migrationBuilder.DropColumn(
                name: "DescriptionEn",
                table: "ShopProducts");

            migrationBuilder.DropColumn(
                name: "NoteEn",
                table: "ShopOrders");

            migrationBuilder.DropColumn(
                name: "TextEn",
                table: "Posts");

            migrationBuilder.DropColumn(
                name: "ReasonEn",
                table: "PointsTransactions");

            migrationBuilder.DropColumn(
                name: "BodyEn",
                table: "Notifications");

            migrationBuilder.DropColumn(
                name: "TitleEn",
                table: "Notifications");

            migrationBuilder.DropColumn(
                name: "NameEn",
                table: "Groups");

            migrationBuilder.DropColumn(
                name: "DescriptionEn",
                table: "Families");

            migrationBuilder.DropColumn(
                name: "NameEn",
                table: "Families");

            migrationBuilder.DropColumn(
                name: "TaglineEn",
                table: "Families");

            migrationBuilder.DropColumn(
                name: "DescriptionEn",
                table: "Events");

            migrationBuilder.DropColumn(
                name: "LocationEn",
                table: "Events");

            migrationBuilder.DropColumn(
                name: "TitleEn",
                table: "Events");

            migrationBuilder.DropColumn(
                name: "NoteEn",
                table: "CurrencyTransactions");

            migrationBuilder.DropColumn(
                name: "TitleEn",
                table: "Conversations");

            migrationBuilder.DropColumn(
                name: "ReasonEn",
                table: "ContentReports");

            migrationBuilder.DropColumn(
                name: "NameEn",
                table: "Churches");

            migrationBuilder.DropColumn(
                name: "TextEn",
                table: "ChatMessages");

            migrationBuilder.DropColumn(
                name: "TitleEn",
                table: "AttendanceSessions");
        }
    }
}
