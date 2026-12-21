using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Saleeb.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class InteractionModule : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<bool>(
                name: "Allowed",
                table: "StudentPublishGrants",
                type: "bit",
                nullable: false,
                defaultValue: false);

            // existing publish grants were "presence = allowed": keep them allowed.
            // Wrapped in EXEC so SQL scripts binding the whole migration batch do not
            // resolve [Allowed] before the ADD COLUMN in the same batch has run.
            migrationBuilder.Sql("EXEC(N'UPDATE [StudentPublishGrants] SET [Allowed] = 1')");

            migrationBuilder.AddColumn<Guid>(
                name: "PredefinedId",
                table: "PostComments",
                type: "uniqueidentifier",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "TextAr",
                table: "PostComments",
                type: "nvarchar(400)",
                maxLength: 400,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "TextEn",
                table: "PostComments",
                type: "nvarchar(400)",
                maxLength: 400,
                nullable: true);

            migrationBuilder.CreateTable(
                name: "CommentCategories",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    FamilyId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    NameAr = table.Column<string>(type: "nvarchar(80)", maxLength: 80, nullable: false),
                    NameEn = table.Column<string>(type: "nvarchar(80)", maxLength: 80, nullable: false),
                    Emoji = table.Column<string>(type: "nvarchar(16)", maxLength: 16, nullable: false),
                    DisplayOrder = table.Column<int>(type: "int", nullable: false),
                    IsActive = table.Column<bool>(type: "bit", nullable: false),
                    Scope = table.Column<string>(type: "nvarchar(12)", maxLength: 12, nullable: false),
                    CreatedAt = table.Column<DateTime>(type: "datetime2", nullable: false),
                    CreatedBy = table.Column<Guid>(type: "uniqueidentifier", nullable: true),
                    UpdatedAt = table.Column<DateTime>(type: "datetime2", nullable: true),
                    UpdatedBy = table.Column<Guid>(type: "uniqueidentifier", nullable: true),
                    IsDeleted = table.Column<bool>(type: "bit", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_CommentCategories", x => x.Id);
                });

            migrationBuilder.CreateTable(
                name: "ContentSaves",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    FamilyId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    UserId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    Kind = table.Column<string>(type: "nvarchar(12)", maxLength: 12, nullable: false),
                    ContentId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    CreatedAt = table.Column<DateTime>(type: "datetime2", nullable: false),
                    CreatedBy = table.Column<Guid>(type: "uniqueidentifier", nullable: true),
                    UpdatedAt = table.Column<DateTime>(type: "datetime2", nullable: true),
                    UpdatedBy = table.Column<Guid>(type: "uniqueidentifier", nullable: true),
                    IsDeleted = table.Column<bool>(type: "bit", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_ContentSaves", x => x.Id);
                    table.ForeignKey(
                        name: "FK_ContentSaves_Users_UserId",
                        column: x => x.UserId,
                        principalTable: "Users",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateTable(
                name: "CommentTemplates",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    FamilyId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    CategoryId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    TextAr = table.Column<string>(type: "nvarchar(320)", maxLength: 320, nullable: false),
                    TextEn = table.Column<string>(type: "nvarchar(320)", maxLength: 320, nullable: false),
                    Emoji = table.Column<string>(type: "nvarchar(16)", maxLength: 16, nullable: false),
                    DisplayOrder = table.Column<int>(type: "int", nullable: false),
                    IsActive = table.Column<bool>(type: "bit", nullable: false),
                    CreatedAt = table.Column<DateTime>(type: "datetime2", nullable: false),
                    CreatedBy = table.Column<Guid>(type: "uniqueidentifier", nullable: true),
                    UpdatedAt = table.Column<DateTime>(type: "datetime2", nullable: true),
                    UpdatedBy = table.Column<Guid>(type: "uniqueidentifier", nullable: true),
                    IsDeleted = table.Column<bool>(type: "bit", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_CommentTemplates", x => x.Id);
                    table.ForeignKey(
                        name: "FK_CommentTemplates_CommentCategories_CategoryId",
                        column: x => x.CategoryId,
                        principalTable: "CommentCategories",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateIndex(
                name: "IX_CommentCategories_FamilyId_DisplayOrder",
                table: "CommentCategories",
                columns: new[] { "FamilyId", "DisplayOrder" });

            migrationBuilder.CreateIndex(
                name: "IX_CommentTemplates_CategoryId",
                table: "CommentTemplates",
                column: "CategoryId");

            migrationBuilder.CreateIndex(
                name: "IX_CommentTemplates_FamilyId_CategoryId_DisplayOrder",
                table: "CommentTemplates",
                columns: new[] { "FamilyId", "CategoryId", "DisplayOrder" });

            migrationBuilder.CreateIndex(
                name: "IX_ContentSaves_UserId_CreatedAt",
                table: "ContentSaves",
                columns: new[] { "UserId", "CreatedAt" });

            migrationBuilder.CreateIndex(
                name: "IX_ContentSaves_UserId_Kind_ContentId",
                table: "ContentSaves",
                columns: new[] { "UserId", "Kind", "ContentId" },
                unique: true,
                filter: "[IsDeleted] = 0");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "CommentTemplates");

            migrationBuilder.DropTable(
                name: "ContentSaves");

            migrationBuilder.DropTable(
                name: "CommentCategories");

            migrationBuilder.DropColumn(
                name: "Allowed",
                table: "StudentPublishGrants");

            migrationBuilder.DropColumn(
                name: "PredefinedId",
                table: "PostComments");

            migrationBuilder.DropColumn(
                name: "TextAr",
                table: "PostComments");

            migrationBuilder.DropColumn(
                name: "TextEn",
                table: "PostComments");
        }
    }
}
