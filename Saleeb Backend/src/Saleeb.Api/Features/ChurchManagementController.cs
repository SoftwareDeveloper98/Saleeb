using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Saleeb.Application.Common;
using Saleeb.Application.Features.ChurchManagement;

namespace Saleeb.Api.Features;

/// <summary>
/// Church Management (merged from Backend 2): grades, classes, guardians, servants, the student registry and
/// their time-bounded assignments. Routes live under <c>/api/v1/church-management</c>; Backend 2's per-church
/// <c>/churches/{churchId}</c> segment is gone because one deployment serves one church. Identifiers are GUIDs.
/// Every endpoint requires a signed-in account with the matching <c>church_management.*</c> permission.
/// </summary>
[ApiController, Route("api/v1/church-management"), Authorize, Produces("application/json")]
public sealed class ChurchManagementController : ControllerBase
{
    private readonly IChurchClassService _classes;
    private readonly IStudentRegistryService _registry;

    public ChurchManagementController(IChurchClassService classes, IStudentRegistryService registry)
    {
        _classes = classes;
        _registry = registry;
    }

    // ------------------------------------------------------------------ grades
    /// <summary>Grades with paging and optional name search (q).</summary>
    [HttpGet("grades"), ProducesResponseType(typeof(PagedResult<GradeDto>), 200)]
    public async Task<PagedResult<GradeDto>> ListGrades([FromQuery] PageQuery p, CancellationToken ct) => await _classes.ListGrades(p, ct);

    [HttpGet("grades/{id:guid}"), ProducesResponseType(typeof(GradeDto), 200)]
    public async Task<GradeDto> GetGrade(Guid id, CancellationToken ct) => await _classes.GetGrade(id, ct);

    /// <summary>Creates a grade (church_management.manage). Names are unique.</summary>
    [HttpPost("grades"), ProducesResponseType(typeof(GradeDto), 201)]
    public async Task<IActionResult> CreateGrade([FromBody] GradeInput input, CancellationToken ct) => (await _classes.CreateGrade(input, ct)).ToActionResult();

    [HttpPut("grades/{id:guid}")]
    public async Task<IActionResult> UpdateGrade(Guid id, [FromBody] GradeInput input, CancellationToken ct) => (await _classes.UpdateGrade(id, input, ct)).ToActionResult();

    /// <summary>Soft-deletes a grade; 409 while classes still use it.</summary>
    [HttpDelete("grades/{id:guid}")]
    public async Task<IActionResult> DeleteGrade(Guid id, CancellationToken ct) => (await _classes.DeleteGrade(id, ct)).ToActionResult();

    // ------------------------------------------------------------------ classes
    /// <summary>Classes with paging, optional familyId / gradeId filters and name search (q).</summary>
    [HttpGet("classes"), ProducesResponseType(typeof(PagedResult<ClassDto>), 200)]
    public async Task<PagedResult<ClassDto>> ListClasses([FromQuery] PageQuery p, [FromQuery] Guid? familyId, [FromQuery] Guid? gradeId, CancellationToken ct) =>
        await _classes.ListClasses(p, familyId, gradeId, ct);

    [HttpGet("classes/{id:guid}"), ProducesResponseType(typeof(ClassDto), 200)]
    public async Task<ClassDto> GetClass(Guid id, CancellationToken ct) => await _classes.GetClass(id, ct);

    /// <summary>Creates a class inside an existing family and grade. Returns 201 with a Location header.</summary>
    [HttpPost("classes"), ProducesResponseType(typeof(ClassDto), 201)]
    public async Task<IActionResult> CreateClass([FromBody] ClassInput input, CancellationToken ct) => (await _classes.CreateClass(input, ct)).ToActionResult();

    /// <summary>Renames a class; the family and grade of a class cannot be changed.</summary>
    [HttpPut("classes/{id:guid}")]
    public async Task<IActionResult> UpdateClass(Guid id, [FromBody] ClassInput input, CancellationToken ct) => (await _classes.UpdateClass(id, input, ct)).ToActionResult();

    /// <summary>Soft-deletes a class; 409 while servants or enrollments reference it.</summary>
    [HttpDelete("classes/{id:guid}")]
    public async Task<IActionResult> DeleteClass(Guid id, CancellationToken ct) => (await _classes.DeleteClass(id, ct)).ToActionResult();

    // ------------------------------------------------------------------ class servants
    /// <summary>Assigns a servant to a class for [fromDate, toDate). Returns 200 with { id } like Backend 2.</summary>
    [HttpPost("classes/{classId:guid}/servants")]
    public async Task<IActionResult> AddClassServant(Guid classId, [FromBody] AssignmentInput input, CancellationToken ct) => (await _classes.AddClassServant(classId, input, ct)).ToActionResult();

    /// <summary>Ends an open class-servant assignment by setting its exclusive end date.</summary>
    [HttpPut("classes/{classId:guid}/servants/{assignmentId:guid}")]
    public async Task<IActionResult> EndClassServant(Guid classId, Guid assignmentId, [FromBody] EndAssignmentInput input, CancellationToken ct) =>
        (await _classes.EndClassServant(classId, assignmentId, input, ct)).ToActionResult();

    // ------------------------------------------------------------------ guardians
    /// <summary>Guardians (reusable parent contacts) with paging and optional search on name or phone (q).</summary>
    [HttpGet("guardians"), ProducesResponseType(typeof(PagedResult<GuardianDto>), 200)]
    public async Task<PagedResult<GuardianDto>> ListGuardians([FromQuery] PageQuery p, CancellationToken ct) => await _registry.ListGuardians(p, ct);

    [HttpGet("guardians/{id:guid}"), ProducesResponseType(typeof(GuardianDto), 200)]
    public async Task<GuardianDto> GetGuardian(Guid id, CancellationToken ct) => await _registry.GetGuardian(id, ct);

    [HttpPost("guardians"), ProducesResponseType(typeof(GuardianDto), 201)]
    public async Task<IActionResult> CreateGuardian([FromBody] GuardianInput input, CancellationToken ct) => (await _registry.CreateGuardian(input, ct)).ToActionResult();

    [HttpPut("guardians/{id:guid}")]
    public async Task<IActionResult> UpdateGuardian(Guid id, [FromBody] GuardianInput input, CancellationToken ct) => (await _registry.UpdateGuardian(id, input, ct)).ToActionResult();

    /// <summary>Soft-deletes a guardian; 409 while linked to a student.</summary>
    [HttpDelete("guardians/{id:guid}")]
    public async Task<IActionResult> DeleteGuardian(Guid id, CancellationToken ct) => (await _registry.DeleteGuardian(id, ct)).ToActionResult();

    // ------------------------------------------------------------------ servants
    /// <summary>Church members registered as assignable servants.</summary>
    [HttpGet("servants"), ProducesResponseType(typeof(PagedResult<ServantDto>), 200)]
    public async Task<PagedResult<ServantDto>> ListServants([FromQuery] PageQuery p, CancellationToken ct) => await _registry.ListServants(p, ct);

    [HttpGet("servants/{id:guid}"), ProducesResponseType(typeof(ServantDto), 200)]
    public async Task<ServantDto> GetServant(Guid id, CancellationToken ct) => await _registry.GetServant(id, ct);

    /// <summary>Registers an existing user as a servant. Grants no permissions; attendance access still follows roles.</summary>
    [HttpPost("servants"), ProducesResponseType(typeof(ServantDto), 201)]
    public async Task<IActionResult> CreateServant([FromBody] ServantInput input, CancellationToken ct) => (await _registry.CreateServant(input, ct)).ToActionResult();

    /// <summary>Soft-deletes a servant; 409 while class or student assignments reference it.</summary>
    [HttpDelete("servants/{id:guid}")]
    public async Task<IActionResult> DeleteServant(Guid id, CancellationToken ct) => (await _registry.DeleteServant(id, ct)).ToActionResult();

    // ------------------------------------------------------------------ students
    /// <summary>Students with paging and optional search (name or code), active familyId / classId / servantId filters.</summary>
    [HttpGet("students"), ProducesResponseType(typeof(PagedResult<StudentDto>), 200)]
    public async Task<PagedResult<StudentDto>> ListStudents([FromQuery] PageQuery p, [FromQuery] string? search, [FromQuery] Guid? familyId, [FromQuery] Guid? classId, [FromQuery] Guid? servantId, CancellationToken ct) =>
        await _registry.ListStudents(p, search, familyId, classId, servantId, ct);

    [HttpGet("students/{id:guid}"), ProducesResponseType(typeof(StudentDto), 200)]
    public async Task<StudentDto> GetStudent(Guid id, CancellationToken ct) => await _registry.GetStudent(id, ct);

    /// <summary>Creates a student registry record. The student may exist without a login; userId optionally links a student account.</summary>
    [HttpPost("students"), ProducesResponseType(typeof(StudentDto), 201)]
    public async Task<IActionResult> CreateStudent([FromBody] StudentInput input, CancellationToken ct) => (await _registry.CreateStudent(input, ct)).ToActionResult();

    /// <summary>Updates name, phone and linked account. The student code is immutable.</summary>
    [HttpPut("students/{id:guid}")]
    public async Task<IActionResult> UpdateStudent(Guid id, [FromBody] StudentInput input, CancellationToken ct) => (await _registry.UpdateStudent(id, input, ct)).ToActionResult();

    /// <summary>Soft-deletes a student; 409 while guardians, private info or assignments reference the record.</summary>
    [HttpDelete("students/{id:guid}")]
    public async Task<IActionResult> DeleteStudent(Guid id, CancellationToken ct) => (await _registry.DeleteStudent(id, ct)).ToActionResult();

    /// <summary>Sets (or replaces) the student's Father or Mother guardian link.</summary>
    [HttpPut("students/{studentId:guid}/guardians")]
    public async Task<IActionResult> SetParent(Guid studentId, [FromBody] ParentInput input, CancellationToken ct) => (await _registry.SetParent(studentId, input, ct)).ToActionResult();

    /// <summary>Sensitive details (address, birth date, confession father). Requires church_management.view_private; 404 when none stored.</summary>
    [HttpGet("students/{studentId:guid}/private-information"), ProducesResponseType(typeof(PrivateStudentInput), 200)]
    public async Task<IActionResult> GetPrivateInfo(Guid studentId, CancellationToken ct)
    {
        var info = await _registry.GetPrivateInfo(studentId, ct);
        return info is null ? NotFound() : Ok(info);
    }

    /// <summary>Creates or replaces the student's sensitive details (church_management.view_private).</summary>
    [HttpPut("students/{studentId:guid}/private-information")]
    public async Task<IActionResult> SetPrivateInfo(Guid studentId, [FromBody] PrivateStudentInput input, CancellationToken ct) => (await _registry.SetPrivateInfo(studentId, input, ct)).ToActionResult();

    // ------------------------------------------------------------------ student assignments
    /// <summary>Opens a family assignment. Periods of one student may not overlap. Returns 200 with { id }.</summary>
    [HttpPost("students/{studentId:guid}/families")]
    public async Task<IActionResult> AddFamilyAssignment(Guid studentId, [FromBody] AssignmentInput input, CancellationToken ct) => (await _registry.AddFamilyAssignment(studentId, input, ct)).ToActionResult();

    /// <summary>Ends an open family assignment; affected class enrollments of that family must end first.</summary>
    [HttpPut("students/{studentId:guid}/families/{assignmentId:guid}")]
    public async Task<IActionResult> EndFamilyAssignment(Guid studentId, Guid assignmentId, [FromBody] EndAssignmentInput input, CancellationToken ct) =>
        (await _registry.EndFamilyAssignment(studentId, assignmentId, input, ct)).ToActionResult();

    /// <summary>Assigns a responsible servant for [fromDate, toDate). Returns 200 with { id }.</summary>
    [HttpPost("students/{studentId:guid}/servants")]
    public async Task<IActionResult> AddServantAssignment(Guid studentId, [FromBody] AssignmentInput input, CancellationToken ct) => (await _registry.AddServantAssignment(studentId, input, ct)).ToActionResult();

    /// <summary>Ends an open student-servant assignment.</summary>
    [HttpPut("students/{studentId:guid}/servants/{assignmentId:guid}")]
    public async Task<IActionResult> EndServantAssignment(Guid studentId, Guid assignmentId, [FromBody] EndAssignmentInput input, CancellationToken ct) =>
        (await _registry.EndServantAssignment(studentId, assignmentId, input, ct)).ToActionResult();

    /// <summary>Enrolls a student in a class. An active family assignment for the class's family must cover the period.</summary>
    [HttpPost("students/{studentId:guid}/enrollments")]
    public async Task<IActionResult> AddEnrollment(Guid studentId, [FromBody] AssignmentInput input, CancellationToken ct) => (await _registry.AddEnrollment(studentId, input, ct)).ToActionResult();

    /// <summary>Ends an open class enrollment.</summary>
    [HttpPut("students/{studentId:guid}/enrollments/{assignmentId:guid}")]
    public async Task<IActionResult> EndEnrollment(Guid studentId, Guid assignmentId, [FromBody] EndAssignmentInput input, CancellationToken ct) =>
        (await _registry.EndEnrollment(studentId, assignmentId, input, ct)).ToActionResult();
}
