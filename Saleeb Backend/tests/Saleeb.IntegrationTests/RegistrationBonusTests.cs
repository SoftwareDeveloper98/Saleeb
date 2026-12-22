using System.Net;
using System.Net.Http.Json;
using Saleeb.Domain;
using Saleeb.Infrastructure.Persistence;
using Microsoft.Extensions.DependencyInjection;

namespace Saleeb.IntegrationTests;

[Collection("api")]
public sealed class RegistrationBonusTests
{
    private readonly TestApp _test;
    public RegistrationBonusTests(TestApp test) => _test = test;

    [Fact]
    public async Task Stafro_registration_bonus_is_created_only_when_registration_is_approved()
    {
        Guid studentId;
        using (var scope = _test.Factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
            var student = new User
            {
                Role = Roles.Student,
                FullName = "Pending Registration Student",
                DisplayName = "Pending Registration Student",
                Phone = "09099010001",
                NationalId = "39999010000001",
                PasswordHash = "not-used-in-this-test",
                Status = "pending"
            };
            studentId = student.Id;
            db.Users.Add(student);
            db.FamilyMembers.Add(new FamilyMember { FamilyId = _test.FamA, UserId = student.Id, RoleInFamily = Roles.Student });
            db.GroupAssignments.Add(new GroupAssignment { GroupId = _test.GroupA1, UserId = student.Id, AssignmentRole = "student" });
            await db.SaveChangesAsync();

            Assert.Empty(db.PointsTransactions.Where(t => t.StudentId == studentId && t.SourceType == "registration_bonus"));
        }

        using var admin = await _test.ClientAsync(userId: _test.Admin);
        var response = await admin.PostAsJsonAsync($"/api/v1/accounts/{studentId}/registration-review", new { approve = true });
        Assert.Equal(HttpStatusCode.NoContent, response.StatusCode);

        using (var scope = _test.Factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
            var bonus = Assert.Single(db.PointsTransactions.Where(t => t.StudentId == studentId && t.SourceType == "registration_bonus"));
            Assert.Equal(_test.FamA, bonus.FamilyId);
            Assert.Equal(50, bonus.Amount);
        }

        var duplicateReview = await admin.PostAsJsonAsync($"/api/v1/accounts/{studentId}/registration-review", new { approve = true });
        Assert.Equal(HttpStatusCode.NotFound, duplicateReview.StatusCode);
    }
}
