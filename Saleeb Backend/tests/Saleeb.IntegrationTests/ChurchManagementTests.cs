using System.Net;
using System.Net.Http.Json;
using Saleeb.Domain;

namespace Saleeb.IntegrationTests;

/// <summary>Church Management module merged from Backend 2: registries, permissions and time-bounded assignment rules.</summary>
[Collection("api")]
public class ChurchManagementTests
{
    private const string Api = "/api/v1/church-management";
    private readonly TestApp _t;
    public ChurchManagementTests(TestApp t) => _t = t;

    private static async Task<Guid> IdOf(HttpResponseMessage r)
    {
        Assert.True(r.StatusCode is HttpStatusCode.Created or HttpStatusCode.OK, $"{r.StatusCode}: {await r.Content.ReadAsStringAsync()}");
        return (await r.J()).GetProperty("id").GetGuid();
    }

    private static async Task<Guid> CreateGrade(HttpClient admin, string name) =>
        await IdOf(await admin.PostAsJsonAsync($"{Api}/grades", new { name }));

    private static async Task<Guid> CreateClass(HttpClient admin, Guid familyId, Guid gradeId, string name) =>
        await IdOf(await admin.PostAsJsonAsync($"{Api}/classes", new { familyId, gradeId, name }));

    private static async Task<Guid> CreateStudent(HttpClient admin, string code, string fullName, Guid? userId = null) =>
        await IdOf(await admin.PostAsJsonAsync($"{Api}/students", new { studentCode = code, fullName, phoneNumber = "01234567890", userId }));

    private static async Task<Guid> CreateGuardian(HttpClient admin, string name) =>
        await IdOf(await admin.PostAsJsonAsync($"{Api}/guardians", new { fullName = name, phoneNumber = "01011111111" }));

    private static async Task<Guid> CreateServantRecord(HttpClient admin, Guid userId) =>
        await IdOf(await admin.PostAsJsonAsync($"{Api}/servants", new { userId }));

    private static async Task Allow(HttpClient admin, Guid userId, params string[] keys) =>
        (await admin.PutAsJsonAsync($"/api/v1/permissions/users/{userId}",
            new { familyId = (Guid?)null, grants = keys.Select(k => new { key = k, effect = "allow" }) })).EnsureSuccessStatusCode();

    private static string Unique(string prefix) => prefix + "-" + Guid.NewGuid().ToString("N")[..8];

    [Fact]
    public async Task Registries_enforce_permissions_validation_and_uniqueness()
    {
        var admin = await _t.ClientAsync();
        var student = await _t.ClientAsync(_t.StuA1);
        var (secretaryId, secretaryPhone) = _t.NewUser(Roles.Secretary, _t.FamA);
        var secretary = await _t.ClientAsync(phone: secretaryPhone);

        // Every endpoint is behind authentication and the church_management.* permissions (admin only by default).
        Assert.Equal(HttpStatusCode.Unauthorized, (await _t.Anonymous().GetAsync($"{Api}/grades")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await student.GetAsync($"{Api}/grades")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await secretary.GetAsync($"{Api}/grades")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await secretary.PostAsJsonAsync($"{Api}/guardians", new { fullName = "A B", phoneNumber = "1" })).StatusCode);

        // The catalogue exposes the new keys, flagged as expected.
        var catalog = await (await admin.GetAsync("/api/v1/permissions/catalog")).J();
        Assert.Contains(catalog.EnumerateArray(), p => p.GetProperty("key").GetString() == "church_management.manage");
        Assert.Contains(catalog.EnumerateArray(), p => p.GetProperty("key").GetString() == "church_management.view_private" && p.GetProperty("sensitive").GetBoolean());

        // View can be delegated without granting management.
        await Allow(admin, secretaryId, "church_management.view");
        Assert.Equal(HttpStatusCode.OK, (await secretary.GetAsync($"{Api}/grades")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await secretary.PostAsJsonAsync($"{Api}/grades", new { name = Unique("Grade") })).StatusCode);
        await Allow(admin, secretaryId, "church_management.view", "church_management.manage");
        Assert.Equal(HttpStatusCode.Created, (await secretary.PostAsJsonAsync($"{Api}/grades", new { name = Unique("Delegated") })).StatusCode);

        // ------------------------------------------------------------ grades
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PostAsJsonAsync($"{Api}/grades", new { name = " " })).StatusCode);
        var gradeName = Unique("Grade 7");
        var gradeResponse = await admin.PostAsJsonAsync($"{Api}/grades", new { name = gradeName });
        Assert.Equal(HttpStatusCode.Created, gradeResponse.StatusCode);
        var grade = await gradeResponse.J();
        var gradeId = grade.GetProperty("id").GetGuid();
        Assert.EndsWith($"/api/v1/church-management/grades/{gradeId}", gradeResponse.Headers.Location!.ToString());
        Assert.Equal(gradeName, grade.GetProperty("name").GetString());
        Assert.Equal(HttpStatusCode.Conflict, (await admin.PostAsJsonAsync($"{Api}/grades", new { name = gradeName.ToUpperInvariant() })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await admin.PutAsJsonAsync($"{Api}/grades/{gradeId}", new { name = gradeName + " A" })).StatusCode);
        Assert.Equal(gradeName + " A", (await (await admin.GetAsync($"{Api}/grades/{gradeId}")).J()).GetProperty("name").GetString());
        var gradeList = await (await admin.GetAsync($"{Api}/grades?q={Uri.EscapeDataString(gradeName)}")).J();
        Assert.Contains(gradeList.GetProperty("items").EnumerateArray(), g => g.GetProperty("id").GetGuid() == gradeId);
        Assert.Equal(HttpStatusCode.NotFound, (await admin.GetAsync($"{Api}/grades/{Guid.NewGuid()}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await admin.PutAsJsonAsync($"{Api}/grades/{Guid.NewGuid()}", new { name = "Nope" })).StatusCode);

        // ------------------------------------------------------------ classes
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PostAsJsonAsync($"{Api}/classes", new { familyId = Guid.NewGuid(), gradeId, name = "Bad" })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PostAsJsonAsync($"{Api}/classes", new { familyId = _t.FamA, gradeId, name = "" })).StatusCode);
        var className = Unique("Class A");
        var classResponse = await admin.PostAsJsonAsync($"{Api}/classes", new { familyId = _t.FamA, gradeId, name = className });
        Assert.Equal(HttpStatusCode.Created, classResponse.StatusCode);
        var classId = (await classResponse.J()).GetProperty("id").GetGuid();
        Assert.EndsWith($"/api/v1/church-management/classes/{classId}", classResponse.Headers.Location!.ToString());
        Assert.Equal(HttpStatusCode.Conflict, (await admin.PostAsJsonAsync($"{Api}/classes", new { familyId = _t.FamA, gradeId, name = className.ToLowerInvariant() })).StatusCode);
        // A grade in use cannot be deleted; class identity (family + grade) is immutable.
        Assert.Equal(HttpStatusCode.Conflict, (await admin.DeleteAsync($"{Api}/grades/{gradeId}")).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PutAsJsonAsync($"{Api}/classes/{classId}", new { familyId = _t.FamB, gradeId, name = className })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await admin.PutAsJsonAsync($"{Api}/classes/{classId}", new { familyId = _t.FamA, gradeId, name = className + " B" })).StatusCode);
        var classList = await (await admin.GetAsync($"{Api}/classes?familyId={_t.FamA}&gradeId={gradeId}")).J();
        Assert.Contains(classList.GetProperty("items").EnumerateArray(), c => c.GetProperty("id").GetGuid() == classId && c.GetProperty("name").GetString() == className + " B");
        Assert.Equal(HttpStatusCode.NotFound, (await admin.GetAsync($"{Api}/classes/{Guid.NewGuid()}")).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await admin.DeleteAsync($"{Api}/classes/{classId}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await admin.GetAsync($"{Api}/classes/{classId}")).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await admin.DeleteAsync($"{Api}/grades/{gradeId}")).StatusCode);
        // soft delete frees the name for reuse
        var reused = await admin.PostAsJsonAsync($"{Api}/grades", new { name = gradeName });
        Assert.Equal(HttpStatusCode.Created, reused.StatusCode);
        Assert.NotEqual(gradeId, (await reused.J()).GetProperty("id").GetGuid());

        // ------------------------------------------------------------ guardians
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PostAsJsonAsync($"{Api}/guardians", new { fullName = "", phoneNumber = "1" })).StatusCode);
        var guardianName = Unique("Guardian");
        var guardianResponse = await admin.PostAsJsonAsync($"{Api}/guardians", new { fullName = guardianName, phoneNumber = "01000001111" });
        Assert.Equal(HttpStatusCode.Created, guardianResponse.StatusCode);
        var guardianId = (await guardianResponse.J()).GetProperty("id").GetGuid();
        Assert.Equal(HttpStatusCode.NoContent, (await admin.PutAsJsonAsync($"{Api}/guardians/{guardianId}", new { fullName = guardianName + " Sr", phoneNumber = "01000002222" })).StatusCode);
        var guardian = await (await admin.GetAsync($"{Api}/guardians/{guardianId}")).J();
        Assert.Equal(guardianName + " Sr", guardian.GetProperty("fullName").GetString());
        Assert.Equal("01000002222", guardian.GetProperty("phoneNumber").GetString());
        var guardianList = await (await admin.GetAsync($"{Api}/guardians?q={Uri.EscapeDataString(guardianName)}")).J();
        Assert.Contains(guardianList.GetProperty("items").EnumerateArray(), g => g.GetProperty("id").GetGuid() == guardianId);
        Assert.Equal(HttpStatusCode.NoContent, (await admin.DeleteAsync($"{Api}/guardians/{guardianId}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await admin.GetAsync($"{Api}/guardians/{guardianId}")).StatusCode);

        // ------------------------------------------------------------ servants
        var (servantUserId, _) = _t.NewUser(Roles.Servant, _t.FamA);
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PostAsJsonAsync($"{Api}/servants", new { userId = Guid.NewGuid() })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PostAsJsonAsync($"{Api}/servants", new { userId = Guid.Empty })).StatusCode);
        var servantResponse = await admin.PostAsJsonAsync($"{Api}/servants", new { userId = servantUserId });
        Assert.Equal(HttpStatusCode.Created, servantResponse.StatusCode);
        var servantId = (await servantResponse.J()).GetProperty("id").GetGuid();
        Assert.Equal(servantUserId, (await (await admin.GetAsync($"{Api}/servants/{servantId}")).J()).GetProperty("userId").GetGuid());
        Assert.Equal(HttpStatusCode.Conflict, (await admin.PostAsJsonAsync($"{Api}/servants", new { userId = servantUserId })).StatusCode);
        var servantList = await (await admin.GetAsync($"{Api}/servants?pageSize=100")).J();
        Assert.Contains(servantList.GetProperty("items").EnumerateArray(), s => s.GetProperty("id").GetGuid() == servantId);
        Assert.Equal(HttpStatusCode.NoContent, (await admin.DeleteAsync($"{Api}/servants/{servantId}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await admin.GetAsync($"{Api}/servants/{servantId}")).StatusCode);

        // ------------------------------------------------------------ students
        var (studentUserId, _) = _t.NewUser(Roles.Student, _t.FamA);
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PostAsJsonAsync($"{Api}/students", new { studentCode = "X1", fullName = "Two Parts", phoneNumber = "010" })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PostAsJsonAsync($"{Api}/students", new { studentCode = "X2", fullName = "Three Part Name", phoneNumber = "010", userId = _t.ServA1 })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PostAsJsonAsync($"{Api}/students", new { studentCode = "X3", fullName = "Three Part Name", phoneNumber = "010", userId = Guid.NewGuid() })).StatusCode);
        var studentCode = Unique("ST");
        var studentResponse = await admin.PostAsJsonAsync($"{Api}/students", new { studentCode, fullName = "Mark Sameh Fawzy", phoneNumber = "01234567890", userId = studentUserId });
        Assert.Equal(HttpStatusCode.Created, studentResponse.StatusCode);
        var studentJson = await studentResponse.J();
        var studentId = studentJson.GetProperty("id").GetGuid();
        Assert.EndsWith($"/api/v1/church-management/students/{studentId}", studentResponse.Headers.Location!.ToString());
        Assert.Equal(studentUserId, studentJson.GetProperty("userId").GetGuid());
        Assert.Equal(HttpStatusCode.Conflict, (await admin.PostAsJsonAsync($"{Api}/students", new { studentCode = studentCode.ToLowerInvariant(), fullName = "Other Three Names", phoneNumber = "012", userId = (Guid?)null })).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await admin.PostAsJsonAsync($"{Api}/students", new { studentCode = Unique("ST"), fullName = "Other Three Names", phoneNumber = "012", userId = studentUserId })).StatusCode);
        // student code is immutable; other fields can change
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PutAsJsonAsync($"{Api}/students/{studentId}", new { studentCode = studentCode + "Z", fullName = "Mark Sameh Fawzy", phoneNumber = "01234567890", userId = studentUserId })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await admin.PutAsJsonAsync($"{Api}/students/{studentId}", new { studentCode, fullName = "Mark Sameh Fawzy Jr", phoneNumber = "01234567891", userId = studentUserId })).StatusCode);
        var updatedStudent = await (await admin.GetAsync($"{Api}/students/{studentId}")).J();
        Assert.Equal("Mark Sameh Fawzy Jr", updatedStudent.GetProperty("fullName").GetString());
        Assert.Equal("01234567891", updatedStudent.GetProperty("phoneNumber").GetString());
        var byCode = await (await admin.GetAsync($"{Api}/students?search={Uri.EscapeDataString(studentCode)}")).J();
        Assert.Contains(byCode.GetProperty("items").EnumerateArray(), s => s.GetProperty("id").GetGuid() == studentId);
        var byName = await (await admin.GetAsync($"{Api}/students?search={Uri.EscapeDataString("Sameh Fawzy Jr")}")).J();
        Assert.Contains(byName.GetProperty("items").EnumerateArray(), s => s.GetProperty("id").GetGuid() == studentId);
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.GetAsync($"{Api}/students?pageSize=101")).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.GetAsync($"{Api}/students?page=0")).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await admin.DeleteAsync($"{Api}/students/{studentId}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await admin.GetAsync($"{Api}/students/{studentId}")).StatusCode);
        // soft delete frees the code and the linked user
        Assert.Equal(HttpStatusCode.Created, (await admin.PostAsJsonAsync($"{Api}/students", new { studentCode, fullName = "Mark Sameh Fawzy", phoneNumber = "01234567890", userId = studentUserId })).StatusCode);
    }

    [Fact]
    public async Task Relationships_and_time_bounded_assignments_enforce_invariants()
    {
        var admin = await _t.ClientAsync();
        var marker = Unique("Stu");
        var studentCode = Unique("SC");
        var (studentUserId, _) = _t.NewUser(Roles.Student, _t.FamA);
        var studentId = await CreateStudent(admin, studentCode, $"Mark Sameh {marker}", studentUserId);
        var gradeId = await CreateGrade(admin, Unique("Grade"));
        var classA = await CreateClass(admin, _t.FamA, gradeId, Unique("ClassA"));
        var classB = await CreateClass(admin, _t.FamB, gradeId, Unique("ClassB"));
        var (servantUserId, _) = _t.NewUser(Roles.Servant, _t.FamA);
        var servantId = await CreateServantRecord(admin, servantUserId);
        var g1 = await CreateGuardian(admin, "Father One");
        var g2 = await CreateGuardian(admin, "Mother One");
        var g3 = await CreateGuardian(admin, "Father Two");

        // ------------------------------------------------------------ parent links: one Father, one Mother
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PutAsJsonAsync($"{Api}/students/{studentId}/guardians", new { guardianId = g1, relationship = "Uncle" })).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await admin.PutAsJsonAsync($"{Api}/students/{studentId}/guardians", new { guardianId = Guid.NewGuid(), relationship = "Father" })).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await admin.PutAsJsonAsync($"{Api}/students/{Guid.NewGuid()}/guardians", new { guardianId = g1, relationship = "Father" })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await admin.PutAsJsonAsync($"{Api}/students/{studentId}/guardians", new { guardianId = g1, relationship = "Father" })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await admin.PutAsJsonAsync($"{Api}/students/{studentId}/guardians", new { guardianId = g1, relationship = "Father" })).StatusCode); // idempotent
        Assert.Equal(HttpStatusCode.NoContent, (await admin.PutAsJsonAsync($"{Api}/students/{studentId}/guardians", new { guardianId = g2, relationship = "Mother" })).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await admin.DeleteAsync($"{Api}/guardians/{g2}")).StatusCode); // still the mother
        Assert.Equal(HttpStatusCode.NoContent, (await admin.PutAsJsonAsync($"{Api}/students/{studentId}/guardians", new { guardianId = g3, relationship = "Father" })).StatusCode); // replaces g1
        Assert.Equal(HttpStatusCode.NoContent, (await admin.DeleteAsync($"{Api}/guardians/{g1}")).StatusCode); // g1 is no longer linked

        // ------------------------------------------------------------ private information is separate and permission-gated
        Assert.Equal(HttpStatusCode.NotFound, (await admin.GetAsync($"{Api}/students/{studentId}/private-information")).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PutAsJsonAsync($"{Api}/students/{studentId}/private-information",
            new { address = new string('a', 351), birthDate = "2012-05-01", confessionFatherName = "Fr. John" })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PutAsJsonAsync($"{Api}/students/{studentId}/private-information",
            new { address = "12 Street", birthDate = "2012-05-01", confessionFatherName = new string('f', 201) })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await admin.PutAsJsonAsync($"{Api}/students/{studentId}/private-information",
            new { address = "12 Street", birthDate = "2012-05-01", confessionFatherName = "Fr. John" })).StatusCode);
        var info = await (await admin.GetAsync($"{Api}/students/{studentId}/private-information")).J();
        Assert.Equal("12 Street", info.GetProperty("address").GetString());
        Assert.Equal("2012-05-01", info.GetProperty("birthDate").GetString());
        Assert.Equal("Fr. John", info.GetProperty("confessionFatherName").GetString());
        // a secretary with view + manage still cannot read private information until view_private is granted
        var (secretaryId, secretaryPhone) = _t.NewUser(Roles.Secretary, _t.FamA);
        var secretary = await _t.ClientAsync(phone: secretaryPhone);
        await Allow(admin, secretaryId, "church_management.view", "church_management.manage");
        Assert.Equal(HttpStatusCode.Forbidden, (await secretary.GetAsync($"{Api}/students/{studentId}/private-information")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await secretary.PutAsJsonAsync($"{Api}/students/{studentId}/private-information", new { address = "Elsewhere" })).StatusCode);
        await Allow(admin, secretaryId, "church_management.view", "church_management.manage", "church_management.view_private");
        Assert.Equal(HttpStatusCode.OK, (await secretary.GetAsync($"{Api}/students/{studentId}/private-information")).StatusCode);
        // private information is not leaked by the student list/detail endpoints
        Assert.DoesNotContain("12 Street", await (await admin.GetAsync($"{Api}/students/{studentId}")).Content.ReadAsStringAsync());
        Assert.DoesNotContain("Fr. John", await (await admin.GetAsync($"{Api}/students?search={studentCode}")).Content.ReadAsStringAsync());
        Assert.Equal(HttpStatusCode.NoContent, (await admin.PutAsJsonAsync($"{Api}/students/{studentId}/private-information", new { address = "12 Street", birthDate = "2012-05-01", confessionFatherName = "Fr. John" })).StatusCode);

        // ------------------------------------------------------------ family assignments: non-overlapping [from, to)
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PostAsJsonAsync($"{Api}/students/{studentId}/families", new { targetId = _t.FamA, fromDate = "2026-01-01", toDate = "2026-01-01" })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PostAsJsonAsync($"{Api}/students/{studentId}/families", new { targetId = _t.FamA, fromDate = "2026-01-01", toDate = "2025-12-31" })).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await admin.PostAsJsonAsync($"{Api}/students/{studentId}/families", new { targetId = Guid.NewGuid(), fromDate = "2026-01-01", toDate = (string?)null })).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await admin.PostAsJsonAsync($"{Api}/students/{Guid.NewGuid()}/families", new { targetId = _t.FamA, fromDate = "2026-01-01", toDate = (string?)null })).StatusCode);
        var famAssign1 = await IdOf(await admin.PostAsJsonAsync($"{Api}/students/{studentId}/families", new { targetId = _t.FamA, fromDate = "2026-01-01", toDate = (string?)null }));
        Assert.Equal(HttpStatusCode.Conflict, (await admin.PostAsJsonAsync($"{Api}/students/{studentId}/families", new { targetId = _t.FamA, fromDate = "2026-02-01", toDate = "2026-04-01" })).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await admin.PostAsJsonAsync($"{Api}/students/{studentId}/families", new { targetId = _t.FamB, fromDate = "2026-02-01", toDate = (string?)null })).StatusCode);
        // adjacent periods are allowed (the end date is exclusive); a closed assignment cannot be ended again
        Assert.Equal(HttpStatusCode.NoContent, (await admin.PutAsJsonAsync($"{Api}/students/{studentId}/families/{famAssign1}", new { toDate = "2026-03-01" })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PutAsJsonAsync($"{Api}/students/{studentId}/families/{famAssign1}", new { toDate = "2026-03-02" })).StatusCode);
        var famAssign2 = await IdOf(await admin.PostAsJsonAsync($"{Api}/students/{studentId}/families", new { targetId = _t.FamA, fromDate = "2026-03-01", toDate = (string?)null }));
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PutAsJsonAsync($"{Api}/students/{studentId}/families/{famAssign2}", new { toDate = "2026-02-28" })).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await admin.PutAsJsonAsync($"{Api}/students/{studentId}/families/{Guid.NewGuid()}", new { toDate = "2026-02-01" })).StatusCode);

        // ------------------------------------------------------------ class enrollments need a covering family assignment
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PostAsJsonAsync($"{Api}/students/{studentId}/enrollments", new { targetId = classA, fromDate = "2026-01-10", toDate = "2026-01-10" })).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await admin.PostAsJsonAsync($"{Api}/students/{studentId}/enrollments", new { targetId = Guid.NewGuid(), fromDate = "2026-01-10", toDate = (string?)null })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PostAsJsonAsync($"{Api}/students/{studentId}/enrollments", new { targetId = classA, fromDate = "2026-01-10", toDate = "2026-04-01" })).StatusCode); // no single assignment covers the period
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PostAsJsonAsync($"{Api}/students/{studentId}/enrollments", new { targetId = classB, fromDate = "2026-03-01", toDate = "2026-06-01" })).StatusCode); // class belongs to another family
        var enr1 = await IdOf(await admin.PostAsJsonAsync($"{Api}/students/{studentId}/enrollments", new { targetId = classA, fromDate = "2026-01-10", toDate = "2026-03-01" }));
        Assert.Equal(HttpStatusCode.Conflict, (await admin.PostAsJsonAsync($"{Api}/students/{studentId}/enrollments", new { targetId = classA, fromDate = "2026-02-01", toDate = "2026-03-01" })).StatusCode);
        var enr2 = await IdOf(await admin.PostAsJsonAsync($"{Api}/students/{studentId}/enrollments", new { targetId = classA, fromDate = "2026-03-01", toDate = "2026-06-01" }));
        // ending rules: only an open assignment can be ended, after its start date
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PutAsJsonAsync($"{Api}/students/{studentId}/enrollments/{enr1}", new { toDate = "2026-02-15" })).StatusCode); // enr1 already ends 2026-03-01
        Assert.Equal(HttpStatusCode.NotFound, (await admin.PutAsJsonAsync($"{Api}/students/{studentId}/enrollments/{Guid.NewGuid()}", new { toDate = "2026-02-20" })).StatusCode);
        // a family assignment cannot end before its family's affected enrollments
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PutAsJsonAsync($"{Api}/students/{studentId}/families/{famAssign2}", new { toDate = "2026-05-01" })).StatusCode);
        // ... but ending exactly when the enrollment ends is allowed
        Assert.Equal(HttpStatusCode.NoContent, (await admin.PutAsJsonAsync($"{Api}/students/{studentId}/families/{famAssign2}", new { toDate = "2026-06-01" })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PutAsJsonAsync($"{Api}/students/{studentId}/families/{famAssign2}", new { toDate = "2026-06-02" })).StatusCode); // already ended
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PutAsJsonAsync($"{Api}/students/{studentId}/enrollments/{enr2}", new { toDate = "2026-06-01" })).StatusCode); // enr2 is already closed
        // an open family assignment now blocks any overlapping family period
        await IdOf(await admin.PostAsJsonAsync($"{Api}/students/{studentId}/families", new { targetId = _t.FamA, fromDate = "2026-06-01", toDate = (string?)null }));
        Assert.Equal(HttpStatusCode.Conflict, (await admin.PostAsJsonAsync($"{Api}/students/{studentId}/families", new { targetId = _t.FamB, fromDate = "2026-07-01", toDate = "2026-08-01" })).StatusCode);
        var openEnrollment = await IdOf(await admin.PostAsJsonAsync($"{Api}/students/{studentId}/enrollments", new { targetId = classA, fromDate = "2026-06-01", toDate = (string?)null }));
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PutAsJsonAsync($"{Api}/students/{studentId}/enrollments/{openEnrollment}", new { toDate = "2026-06-01" })).StatusCode); // end must be after start
        Assert.Equal(HttpStatusCode.NoContent, (await admin.PutAsJsonAsync($"{Api}/students/{studentId}/enrollments/{openEnrollment}", new { toDate = "2026-07-01" })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PutAsJsonAsync($"{Api}/students/{studentId}/enrollments/{openEnrollment}", new { toDate = "2026-07-02" })).StatusCode); // already ended
        await IdOf(await admin.PostAsJsonAsync($"{Api}/students/{studentId}/enrollments", new { targetId = classA, fromDate = "2026-07-01", toDate = (string?)null })); // adjacent to the ended one

        // ------------------------------------------------------------ responsible-servant assignments
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PostAsJsonAsync($"{Api}/students/{studentId}/servants", new { targetId = servantId, fromDate = "2026-01-01", toDate = "2025-01-01" })).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await admin.PostAsJsonAsync($"{Api}/students/{studentId}/servants", new { targetId = Guid.NewGuid(), fromDate = "2026-01-01", toDate = (string?)null })).StatusCode);
        var servantAssign1 = await IdOf(await admin.PostAsJsonAsync($"{Api}/students/{studentId}/servants", new { targetId = servantId, fromDate = "2026-01-01", toDate = (string?)null }));
        Assert.Equal(HttpStatusCode.Conflict, (await admin.PostAsJsonAsync($"{Api}/students/{studentId}/servants", new { targetId = servantId, fromDate = "2026-05-01", toDate = "2026-06-01" })).StatusCode);

        // active-assignment filters on the student list
        async Task<bool> ListedAs(string query) =>
            (await (await admin.GetAsync($"{Api}/students?search={studentCode}&{query}")).J()).GetProperty("items").EnumerateArray()
                .Any(s => s.GetProperty("id").GetGuid() == studentId);
        Assert.True(await ListedAs($"familyId={_t.FamA}"));
        Assert.False(await ListedAs($"familyId={_t.FamB}"));
        Assert.True(await ListedAs($"classId={classA}"));
        Assert.False(await ListedAs($"classId={classB}"));
        Assert.True(await ListedAs($"servantId={servantId}"));

        Assert.Equal(HttpStatusCode.NoContent, (await admin.PutAsJsonAsync($"{Api}/students/{studentId}/servants/{servantAssign1}", new { toDate = "2026-02-01" })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PutAsJsonAsync($"{Api}/students/{studentId}/servants/{servantAssign1}", new { toDate = "2026-02-10" })).StatusCode);
        Assert.False(await ListedAs($"servantId={servantId}")); // ended assignments no longer match the active filter
        await IdOf(await admin.PostAsJsonAsync($"{Api}/students/{studentId}/servants", new { targetId = servantId, fromDate = "2026-02-01", toDate = "2026-03-01" }));
        await IdOf(await admin.PostAsJsonAsync($"{Api}/students/{studentId}/servants", new { targetId = servantId, fromDate = "2026-03-01", toDate = (string?)null }));
        Assert.True(await ListedAs($"servantId={servantId}"));

        // ------------------------------------------------------------ class-servant assignments
        Assert.Equal(HttpStatusCode.NotFound, (await admin.PostAsJsonAsync($"{Api}/classes/{Guid.NewGuid()}/servants", new { targetId = servantId, fromDate = "2026-01-01", toDate = (string?)null })).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await admin.PostAsJsonAsync($"{Api}/classes/{classA}/servants", new { targetId = Guid.NewGuid(), fromDate = "2026-01-01", toDate = (string?)null })).StatusCode);
        var classServant1 = await IdOf(await admin.PostAsJsonAsync($"{Api}/classes/{classA}/servants", new { targetId = servantId, fromDate = "2026-01-01", toDate = (string?)null }));
        Assert.Equal(HttpStatusCode.Conflict, (await admin.PostAsJsonAsync($"{Api}/classes/{classA}/servants", new { targetId = servantId, fromDate = "2026-05-01", toDate = "2026-06-01" })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await admin.PutAsJsonAsync($"{Api}/classes/{classA}/servants/{classServant1}", new { toDate = "2026-02-01" })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PutAsJsonAsync($"{Api}/classes/{classA}/servants/{classServant1}", new { toDate = "2026-02-10" })).StatusCode);
        await IdOf(await admin.PostAsJsonAsync($"{Api}/classes/{classA}/servants", new { targetId = servantId, fromDate = "2026-02-01", toDate = "2026-03-01" }));

        // ------------------------------------------------------------ delete guards keep history intact
        Assert.Equal(HttpStatusCode.Conflict, (await admin.DeleteAsync($"{Api}/classes/{classA}")).StatusCode); // has enrollments and class servants
        Assert.Equal(HttpStatusCode.NoContent, (await admin.DeleteAsync($"{Api}/classes/{classB}")).StatusCode); // class B is empty and may be deleted
        Assert.Equal(HttpStatusCode.Conflict, (await admin.DeleteAsync($"{Api}/servants/{servantId}")).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await admin.DeleteAsync($"{Api}/students/{studentId}")).StatusCode); // has links, private info and assignments
        Assert.Equal(HttpStatusCode.Conflict, (await admin.DeleteAsync($"{Api}/guardians/{g3}")).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await admin.DeleteAsync($"{Api}/grades/{gradeId}")).StatusCode);
    }
}
