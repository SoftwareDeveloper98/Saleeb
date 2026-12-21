using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;
using Saleeb.Domain;

namespace Saleeb.Application.Features.ChurchManagement;

public interface IStudentRegistryService
{
    // Guardians
    Task<PagedResult<GuardianDto>> ListGuardians(PageQuery p, CancellationToken ct);
    Task<GuardianDto> GetGuardian(Guid id, CancellationToken ct);
    Task<ApiResult> CreateGuardian(GuardianInput input, CancellationToken ct);
    Task<ApiResult> UpdateGuardian(Guid id, GuardianInput input, CancellationToken ct);
    Task<ApiResult> DeleteGuardian(Guid id, CancellationToken ct);

    // Servants (church members who may be assigned as responsible servants)
    Task<PagedResult<ServantDto>> ListServants(PageQuery p, CancellationToken ct);
    Task<ServantDto> GetServant(Guid id, CancellationToken ct);
    Task<ApiResult> CreateServant(ServantInput input, CancellationToken ct);
    Task<ApiResult> DeleteServant(Guid id, CancellationToken ct);

    // Students
    Task<PagedResult<StudentDto>> ListStudents(PageQuery p, string? search, Guid? familyId, Guid? classId, Guid? servantId, CancellationToken ct);
    Task<StudentDto> GetStudent(Guid id, CancellationToken ct);
    Task<ApiResult> CreateStudent(StudentInput input, CancellationToken ct);
    Task<ApiResult> UpdateStudent(Guid id, StudentInput input, CancellationToken ct);
    Task<ApiResult> DeleteStudent(Guid id, CancellationToken ct);

    // Parent links and sensitive details
    Task<ApiResult> SetParent(Guid studentId, ParentInput input, CancellationToken ct);
    Task<PrivateStudentInput?> GetPrivateInfo(Guid studentId, CancellationToken ct);
    Task<ApiResult> SetPrivateInfo(Guid studentId, PrivateStudentInput input, CancellationToken ct);

    // Time-bounded assignments (family, responsible servant, class enrollment)
    Task<ApiResult> AddFamilyAssignment(Guid studentId, AssignmentInput input, CancellationToken ct);
    Task<ApiResult> EndFamilyAssignment(Guid studentId, Guid assignmentId, EndAssignmentInput input, CancellationToken ct);
    Task<ApiResult> AddServantAssignment(Guid studentId, AssignmentInput input, CancellationToken ct);
    Task<ApiResult> EndServantAssignment(Guid studentId, Guid assignmentId, EndAssignmentInput input, CancellationToken ct);
    Task<ApiResult> AddEnrollment(Guid studentId, AssignmentInput input, CancellationToken ct);
    Task<ApiResult> EndEnrollment(Guid studentId, Guid assignmentId, EndAssignmentInput input, CancellationToken ct);
}

/// <summary>
/// Student profiles, guardians, servants and their time-bounded assignments, merged from Backend 2's
/// Church Management module. Assignment periods are [FromDate, ToDate) and never overlap for the same pair;
/// private information is stored separately and only reachable through <c>church_management.view_private</c>.
/// </summary>
public sealed class StudentRegistryService : ChurchManagementService, IStudentRegistryService
{
    private const string BaseRoute = "/api/v1/church-management";

    public StudentRegistryService(IAppDbContext db, IAccessService a) : base(db, a) { }

    // ------------------------------------------------------------ guardians
    public async Task<PagedResult<GuardianDto>> ListGuardians(PageQuery p, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.View, null, ct);
        var q = _db.Guardians.AsNoTracking();
        if (!string.IsNullOrWhiteSpace(p.Q))
        {
            var pattern = Text.Like(p.Q!);
            q = q.Where(x => EF.Functions.Like(x.FullName, pattern, "\\") || EF.Functions.Like(x.PhoneNumber, pattern, "\\"));
        }
        q = q.OrderBy(x => x.CreatedAt).ThenBy(x => x.Id);
        return await q.ToPagedAsync(p, x => new GuardianDto(x.Id, x.FullName, x.PhoneNumber), ct);
    }

    public async Task<GuardianDto> GetGuardian(Guid id, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.View, null, ct);
        var item = await _db.Guardians.AsNoTracking().FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw ApiException.NotFound("Guardian");
        return new GuardianDto(item.Id, item.FullName, item.PhoneNumber);
    }

    public async Task<ApiResult> CreateGuardian(GuardianInput input, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.Manage, null, ct);
        var (fullName, phone) = ValidateGuardian(input);
        var item = new Guardian { FullName = fullName, PhoneNumber = phone, CreatedBy = _a.UserId };
        _db.Guardians.Add(item);
        Audit("guardian.create", item.Id);
        await SaveAsync(ct);
        return Created($"{BaseRoute}/guardians/{item.Id}", new GuardianDto(item.Id, item.FullName, item.PhoneNumber));
    }

    public async Task<ApiResult> UpdateGuardian(Guid id, GuardianInput input, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.Manage, null, ct);
        var (fullName, phone) = ValidateGuardian(input);
        var item = await _db.Guardians.FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw ApiException.NotFound("Guardian");
        item.FullName = fullName;
        item.PhoneNumber = phone;
        item.UpdatedBy = _a.UserId;
        Audit("guardian.update", item.Id);
        await SaveAsync(ct);
        return NoContent();
    }

    public async Task<ApiResult> DeleteGuardian(Guid id, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.Manage, null, ct);
        var item = await _db.Guardians.FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw ApiException.NotFound("Guardian");
        if (await _db.StudentGuardians.AnyAsync(x => x.GuardianId == id, ct))
            throw ApiException.Conflict("The guardian is still linked to a student.", "guardian_in_use");
        item.IsDeleted = true;
        item.UpdatedBy = _a.UserId;
        Audit("guardian.delete", item.Id);
        await SaveAsync(ct);
        return NoContent();
    }

    private static (string FullName, string Phone) ValidateGuardian(GuardianInput? input)
    {
        if (input is null || !ValidText(input.FullName, 200) || !ValidText(input.PhoneNumber, 25))
            throw ApiException.Validation("fullName", "Provide a name (up to 200 characters) and a phone number (up to 25 characters).");
        return (input.FullName.Trim(), input.PhoneNumber.Trim());
    }

    // ------------------------------------------------------------ servants
    public async Task<PagedResult<ServantDto>> ListServants(PageQuery p, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.View, null, ct);
        var q = _db.Servants.AsNoTracking().OrderBy(x => x.CreatedAt).ThenBy(x => x.Id);
        return await q.ToPagedAsync(p, x => new ServantDto(x.Id, x.UserId), ct);
    }

    public async Task<ServantDto> GetServant(Guid id, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.View, null, ct);
        var item = await _db.Servants.AsNoTracking().FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw ApiException.NotFound("Servant");
        return new ServantDto(item.Id, item.UserId);
    }

    public async Task<ApiResult> CreateServant(ServantInput input, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.Manage, null, ct);
        if (input is null || input.UserId == Guid.Empty || !await _db.Users.AnyAsync(x => x.Id == input.UserId, ct))
            throw ApiException.Validation("userId", "The linked user must exist.");
        if (await _db.Servants.AnyAsync(x => x.UserId == input.UserId, ct))
            throw ApiException.Conflict("The user is already registered as a servant.", "servant_exists");
        var item = new Servant { UserId = input.UserId, CreatedBy = _a.UserId };
        _db.Servants.Add(item);
        Audit("servant.create", item.Id, input.UserId.ToString());
        await SaveAsync(ct);
        return Created($"{BaseRoute}/servants/{item.Id}", new ServantDto(item.Id, item.UserId));
    }

    public async Task<ApiResult> DeleteServant(Guid id, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.Manage, null, ct);
        var item = await _db.Servants.FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw ApiException.NotFound("Servant");
        if (await _db.ClassServants.AnyAsync(x => x.ServantId == id, ct) || await _db.StudentServantAssignments.AnyAsync(x => x.ServantId == id, ct))
            throw ApiException.Conflict("The servant is still assigned to a class or student.", "servant_in_use");
        item.IsDeleted = true;
        item.UpdatedBy = _a.UserId;
        Audit("servant.delete", item.Id);
        await SaveAsync(ct);
        return NoContent();
    }

    // ------------------------------------------------------------ students
    public async Task<PagedResult<StudentDto>> ListStudents(PageQuery p, string? search, Guid? familyId, Guid? classId, Guid? servantId, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.View, null, ct);
        var q = _db.Students.AsNoTracking();
        var term = string.IsNullOrWhiteSpace(search) ? p.Q : search;
        if (!string.IsNullOrWhiteSpace(term))
        {
            var pattern = Text.Like(term);
            q = q.Where(x => EF.Functions.Like(x.FullName, pattern, "\\") || EF.Functions.Like(x.StudentCode, pattern, "\\"));
        }
        if (familyId.HasValue)
        {
            var family = familyId.Value;
            q = q.Where(x => _db.StudentFamilyAssignments.Any(a => a.StudentId == x.Id && a.FamilyId == family && a.ToDate == null));
        }
        if (classId.HasValue)
        {
            var cls = classId.Value;
            q = q.Where(x => _db.StudentClassEnrollments.Any(a => a.StudentId == x.Id && a.ClassId == cls && a.ToDate == null));
        }
        if (servantId.HasValue)
        {
            var servant = servantId.Value;
            q = q.Where(x => _db.StudentServantAssignments.Any(a => a.StudentId == x.Id && a.ServantId == servant && a.ToDate == null));
        }
        q = q.OrderBy(x => x.CreatedAt).ThenBy(x => x.Id);
        return await q.ToPagedAsync(p, x => new StudentDto(x.Id, x.StudentCode, x.FullName, x.PhoneNumber, x.UserId), ct);
    }

    public async Task<StudentDto> GetStudent(Guid id, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.View, null, ct);
        var item = await _db.Students.AsNoTracking().FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw ApiException.NotFound("Student");
        return new StudentDto(item.Id, item.StudentCode, item.FullName, item.PhoneNumber, item.UserId);
    }

    public async Task<ApiResult> CreateStudent(StudentInput input, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.Manage, null, ct);
        var (code, fullName, phone, userId) = await ValidateStudentAsync(input, null, ct);
        if (await _db.Students.AnyAsync(x => x.StudentCode.ToLower() == code.ToLower(), ct))
            throw ApiException.Conflict("A student with this code already exists.", "student_code_exists");
        var item = new Student { StudentCode = code, FullName = fullName, PhoneNumber = phone, UserId = userId, CreatedBy = _a.UserId };
        _db.Students.Add(item);
        Audit("student.create", item.Id, code);
        await SaveAsync(ct);
        return Created($"{BaseRoute}/students/{item.Id}", new StudentDto(item.Id, item.StudentCode, item.FullName, item.PhoneNumber, item.UserId));
    }

    public async Task<ApiResult> UpdateStudent(Guid id, StudentInput input, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.Manage, null, ct);
        var (code, fullName, phone, userId) = await ValidateStudentAsync(input, id, ct);
        var item = await _db.Students.FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw ApiException.NotFound("Student");
        if (item.StudentCode != code) throw ApiException.Validation("studentCode", "The resource identifiers cannot be changed.");
        item.FullName = fullName;
        item.PhoneNumber = phone;
        item.UserId = userId;
        item.UpdatedBy = _a.UserId;
        Audit("student.update", item.Id, code);
        await SaveAsync(ct);
        return NoContent();
    }

    public async Task<ApiResult> DeleteStudent(Guid id, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.Manage, null, ct);
        var item = await _db.Students.FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw ApiException.NotFound("Student");
        if (await _db.StudentGuardians.AnyAsync(x => x.StudentId == id, ct)
            || await _db.StudentPrivateInfos.AnyAsync(x => x.StudentId == id, ct)
            || await _db.StudentFamilyAssignments.AnyAsync(x => x.StudentId == id, ct)
            || await _db.StudentServantAssignments.AnyAsync(x => x.StudentId == id, ct)
            || await _db.StudentClassEnrollments.AnyAsync(x => x.StudentId == id, ct))
            throw ApiException.Conflict("The student still has related records.", "student_in_use");
        item.IsDeleted = true;
        item.UpdatedBy = _a.UserId;
        Audit("student.delete", item.Id);
        await SaveAsync(ct);
        return NoContent();
    }

    private async Task<(string Code, string FullName, string Phone, Guid? UserId)> ValidateStudentAsync(StudentInput? input, Guid? excludingId, CancellationToken ct)
    {
        if (input is null) throw ApiException.Validation("studentCode", "Provide a student code, a name with at least three parts, and a phone number.");
        if (!ValidText(input.StudentCode, 50)) throw ApiException.Validation("studentCode", "Provide a student code (up to 50 characters).");
        if (!ValidText(input.FullName, 200) || input.FullName.Split(' ', StringSplitOptions.RemoveEmptyEntries).Length < 3)
            throw ApiException.Validation("fullName", "Provide a full name with at least three parts.");
        if (!ValidText(input.PhoneNumber, 25)) throw ApiException.Validation("phoneNumber", "Provide a phone number (up to 25 characters).");
        var user = input.UserId;
        if (user.HasValue)
        {
            var linked = user.Value == Guid.Empty
                ? null
                : await _db.Users.AsNoTracking().FirstOrDefaultAsync(x => x.Id == user.Value, ct);
            if (linked is null || linked.Role != Roles.Student)
                throw ApiException.Validation("userId", "The linked user must be a student account.");
            if (await _db.Students.AnyAsync(x => x.UserId == user && (excludingId == null || x.Id != excludingId), ct))
                throw ApiException.Conflict("The user is already linked to another student.", "student_user_exists");
        }
        return (input.StudentCode!.Trim(), input.FullName!.Trim(), input.PhoneNumber!.Trim(), user);
    }

    // ------------------------------------------------------------ parent links and private information
    public async Task<ApiResult> SetParent(Guid studentId, ParentInput input, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.Manage, null, ct);
        if (input is null || input.Relationship is not ("Father" or "Mother"))
            throw ApiException.Validation("relationship", "Choose Father or Mother.");
        if (!await _db.Students.AnyAsync(x => x.Id == studentId, ct)) throw ApiException.NotFound("Student");
        if (!await _db.Guardians.AnyAsync(x => x.Id == input.GuardianId, ct)) throw ApiException.NotFound("Guardian");

        var strategy = _db.Database.CreateExecutionStrategy();
        await strategy.ExecuteAsync(async () =>
        {
            _db.ChangeTracker.Clear();
            var previous = await _db.StudentGuardians.SingleOrDefaultAsync(x => x.StudentId == studentId && x.Relationship == input.Relationship, ct);
            if (previous?.GuardianId == input.GuardianId) return;
            // Retire the old link in its own statement so the one-per-relationship filtered index never sees two live rows.
            await using var tx = await _db.Database.BeginTransactionAsync(ct);
            if (previous is not null)
            {
                previous.IsDeleted = true;
                previous.UpdatedBy = _a.UserId;
                await _db.SaveChangesAsync(ct);
            }
            _db.StudentGuardians.Add(new StudentGuardian { StudentId = studentId, GuardianId = input.GuardianId, Relationship = input.Relationship, CreatedBy = _a.UserId });
            Audit("student.guardian.set", studentId, input.Relationship + ":" + input.GuardianId);
            await SaveAsync(ct);
            await tx.CommitAsync(ct);
        });
        return NoContent();
    }

    public async Task<PrivateStudentInput?> GetPrivateInfo(Guid studentId, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.ViewPrivate, null, ct);
        if (!await _db.Students.AnyAsync(x => x.Id == studentId, ct)) throw ApiException.NotFound("Student");
        var row = await _db.StudentPrivateInfos.AsNoTracking().FirstOrDefaultAsync(x => x.StudentId == studentId, ct);
        return row is null ? null : new PrivateStudentInput(row.Address, row.BirthDate, row.ConfessionFatherName);
    }

    public async Task<ApiResult> SetPrivateInfo(Guid studentId, PrivateStudentInput input, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.ViewPrivate, null, ct);
        if (input is null) throw ApiException.Validation("address", "Provide the private information.");
        if (input.Address?.Trim().Length > 350)
            throw ApiException.Validation("address", "The address exceeds the maximum length.");
        if (input.ConfessionFatherName?.Trim().Length > 200)
            throw ApiException.Validation("confessionFatherName", "The confession father name exceeds the maximum length.");
        if (!await _db.Students.AnyAsync(x => x.Id == studentId, ct)) throw ApiException.NotFound("Student");
        var row = await _db.StudentPrivateInfos.FirstOrDefaultAsync(x => x.StudentId == studentId, ct);
        if (row is null)
        {
            row = new StudentPrivateInformation { StudentId = studentId, CreatedBy = _a.UserId };
            _db.StudentPrivateInfos.Add(row);
        }
        row.Address = input.Address?.Trim();
        row.BirthDate = input.BirthDate;
        row.ConfessionFatherName = input.ConfessionFatherName?.Trim();
        row.UpdatedBy = _a.UserId;
        Audit("student.private.set", studentId);
        await SaveAsync(ct);
        return NoContent();
    }

    // ------------------------------------------------------------ family assignments
    public async Task<ApiResult> AddFamilyAssignment(Guid studentId, AssignmentInput input, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.Manage, null, ct);
        EnsureAssignmentInput(input);
        if (!await _db.Students.AnyAsync(x => x.Id == studentId, ct)) throw ApiException.NotFound("Student");
        if (!await _db.Families.AnyAsync(x => x.Id == input!.TargetId, ct)) throw ApiException.NotFound("Family");
        var from = input!.FromDate;
        var to = input.ToDate;
        var overlap = to is null
            ? await _db.StudentFamilyAssignments.AnyAsync(x => x.StudentId == studentId && (x.ToDate == null || x.ToDate > from), ct)
            : await _db.StudentFamilyAssignments.AnyAsync(x => x.StudentId == studentId && x.FromDate < to && (x.ToDate == null || x.ToDate > from), ct);
        if (overlap) throw ApiException.Conflict("The student already has an overlapping family assignment.", "assignment_overlap");
        var row = new StudentFamilyAssignment { StudentId = studentId, FamilyId = input.TargetId, FromDate = from, ToDate = to, CreatedBy = _a.UserId };
        _db.StudentFamilyAssignments.Add(row);
        Audit("student.family.add", studentId, input.TargetId.ToString());
        await SaveAsync(ct);
        return Ok(new CreatedDto(row.Id));
    }

    public async Task<ApiResult> EndFamilyAssignment(Guid studentId, Guid assignmentId, EndAssignmentInput input, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.Manage, null, ct);
        var row = await _db.StudentFamilyAssignments.FirstOrDefaultAsync(x => x.StudentId == studentId && x.Id == assignmentId, ct)
            ?? throw ApiException.NotFound("Assignment");
        EnsureCanEnd(row.FromDate, row.ToDate, input);
        var end = input!.ToDate;
        var familyId = row.FamilyId;
        var blocked = await _db.StudentClassEnrollments.AnyAsync(e => e.StudentId == studentId
            && (e.ToDate == null || e.ToDate > end)
            && _db.ChurchClasses.Any(c => c.Id == e.ClassId && c.FamilyId == familyId), ct);
        if (blocked) throw ApiException.Validation("toDate", "End the student's affected class enrollments first.");
        row.ToDate = end;
        row.UpdatedBy = _a.UserId;
        Audit("student.family.end", studentId, $"{assignmentId}@{end:yyyy-MM-dd}");
        await SaveAsync(ct);
        return NoContent();
    }

    // ------------------------------------------------------------ responsible-servant assignments
    public async Task<ApiResult> AddServantAssignment(Guid studentId, AssignmentInput input, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.Manage, null, ct);
        EnsureAssignmentInput(input);
        if (!await _db.Students.AnyAsync(x => x.Id == studentId, ct)) throw ApiException.NotFound("Student");
        if (!await _db.Servants.AnyAsync(x => x.Id == input!.TargetId, ct)) throw ApiException.NotFound("Servant");
        var target = input!.TargetId;
        var from = input.FromDate;
        var to = input.ToDate;
        var overlap = to is null
            ? await _db.StudentServantAssignments.AnyAsync(x => x.StudentId == studentId && x.ServantId == target && (x.ToDate == null || x.ToDate > from), ct)
            : await _db.StudentServantAssignments.AnyAsync(x => x.StudentId == studentId && x.ServantId == target && x.FromDate < to && (x.ToDate == null || x.ToDate > from), ct);
        if (overlap) throw ApiException.Conflict("The servant already has an overlapping assignment for this student.", "assignment_overlap");
        var row = new StudentServantAssignment { StudentId = studentId, ServantId = target, FromDate = from, ToDate = to, CreatedBy = _a.UserId };
        _db.StudentServantAssignments.Add(row);
        Audit("student.servant.add", studentId, target.ToString());
        await SaveAsync(ct);
        return Ok(new CreatedDto(row.Id));
    }

    public async Task<ApiResult> EndServantAssignment(Guid studentId, Guid assignmentId, EndAssignmentInput input, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.Manage, null, ct);
        var row = await _db.StudentServantAssignments.FirstOrDefaultAsync(x => x.StudentId == studentId && x.Id == assignmentId, ct)
            ?? throw ApiException.NotFound("Assignment");
        EnsureCanEnd(row.FromDate, row.ToDate, input);
        row.ToDate = input!.ToDate;
        row.UpdatedBy = _a.UserId;
        Audit("student.servant.end", studentId, $"{assignmentId}@{input.ToDate:yyyy-MM-dd}");
        await SaveAsync(ct);
        return NoContent();
    }

    // ------------------------------------------------------------ class enrollments
    public async Task<ApiResult> AddEnrollment(Guid studentId, AssignmentInput input, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.Manage, null, ct);
        EnsureAssignmentInput(input);
        if (!await _db.Students.AnyAsync(x => x.Id == studentId, ct)) throw ApiException.NotFound("Student");
        var target = input!.TargetId;
        var familyId = await _db.ChurchClasses.Where(x => x.Id == target).Select(x => (Guid?)x.FamilyId).SingleOrDefaultAsync(ct)
            ?? throw ApiException.NotFound("Class");
        var from = input.FromDate;
        var to = input.ToDate;
        var covered = to is null
            ? await _db.StudentFamilyAssignments.AnyAsync(x => x.StudentId == studentId && x.FamilyId == familyId && x.FromDate <= from && x.ToDate == null, ct)
            : await _db.StudentFamilyAssignments.AnyAsync(x => x.StudentId == studentId && x.FamilyId == familyId && x.FromDate <= from && (x.ToDate == null || x.ToDate >= to), ct);
        if (!covered) throw ApiException.Validation("targetId", "The student's family assignment must cover the enrollment period.");
        var overlap = to is null
            ? await _db.StudentClassEnrollments.AnyAsync(x => x.StudentId == studentId && x.ClassId == target && (x.ToDate == null || x.ToDate > from), ct)
            : await _db.StudentClassEnrollments.AnyAsync(x => x.StudentId == studentId && x.ClassId == target && x.FromDate < to && (x.ToDate == null || x.ToDate > from), ct);
        if (overlap) throw ApiException.Conflict("The student is already enrolled in this class for an overlapping period.", "assignment_overlap");
        var row = new StudentClassEnrollment { StudentId = studentId, ClassId = target, FromDate = from, ToDate = to, CreatedBy = _a.UserId };
        _db.StudentClassEnrollments.Add(row);
        Audit("student.enrollment.add", studentId, target.ToString());
        await SaveAsync(ct);
        return Ok(new CreatedDto(row.Id));
    }

    public async Task<ApiResult> EndEnrollment(Guid studentId, Guid assignmentId, EndAssignmentInput input, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.Manage, null, ct);
        var row = await _db.StudentClassEnrollments.FirstOrDefaultAsync(x => x.StudentId == studentId && x.Id == assignmentId, ct)
            ?? throw ApiException.NotFound("Assignment");
        EnsureCanEnd(row.FromDate, row.ToDate, input);
        row.ToDate = input!.ToDate;
        row.UpdatedBy = _a.UserId;
        Audit("student.enrollment.end", studentId, $"{assignmentId}@{input.ToDate:yyyy-MM-dd}");
        await SaveAsync(ct);
        return NoContent();
    }
}
