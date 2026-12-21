using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;
using Saleeb.Domain;

namespace Saleeb.Application.Features.ChurchManagement;

public interface IChurchClassService
{
    // Grades
    Task<PagedResult<GradeDto>> ListGrades(PageQuery p, CancellationToken ct);
    Task<GradeDto> GetGrade(Guid id, CancellationToken ct);
    Task<ApiResult> CreateGrade(GradeInput input, CancellationToken ct);
    Task<ApiResult> UpdateGrade(Guid id, GradeInput input, CancellationToken ct);
    Task<ApiResult> DeleteGrade(Guid id, CancellationToken ct);

    // Classes
    Task<PagedResult<ClassDto>> ListClasses(PageQuery p, Guid? familyId, Guid? gradeId, CancellationToken ct);
    Task<ClassDto> GetClass(Guid id, CancellationToken ct);
    Task<ApiResult> CreateClass(ClassInput input, CancellationToken ct);
    Task<ApiResult> UpdateClass(Guid id, ClassInput input, CancellationToken ct);
    Task<ApiResult> DeleteClass(Guid id, CancellationToken ct);

    // Servants serving a class over time
    Task<ApiResult> AddClassServant(Guid classId, AssignmentInput input, CancellationToken ct);
    Task<ApiResult> EndClassServant(Guid classId, Guid assignmentId, EndAssignmentInput input, CancellationToken ct);
}

/// <summary>
/// Grades, classes and class-servant assignments, merged from Backend 2's Church Management module.
/// All operations are church-wide and gated by the <c>church_management.*</c> permissions.
/// </summary>
public sealed class ChurchClassService : ChurchManagementService, IChurchClassService
{
    private const string BaseRoute = "/api/v1/church-management";

    public ChurchClassService(IAppDbContext db, IAccessService a) : base(db, a) { }

    // ------------------------------------------------------------ grades
    public async Task<PagedResult<GradeDto>> ListGrades(PageQuery p, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.View, null, ct);
        var q = _db.Grades.AsNoTracking();
        if (!string.IsNullOrWhiteSpace(p.Q)) q = q.Where(x => EF.Functions.Like(x.Name, Text.Like(p.Q!), "\\"));
        q = q.OrderBy(x => x.CreatedAt).ThenBy(x => x.Id);
        return await q.ToPagedAsync(p, x => new GradeDto(x.Id, x.Name), ct);
    }

    public async Task<GradeDto> GetGrade(Guid id, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.View, null, ct);
        var grade = await _db.Grades.AsNoTracking().FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw ApiException.NotFound("Grade");
        return new GradeDto(grade.Id, grade.Name);
    }

    public async Task<ApiResult> CreateGrade(GradeInput input, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.Manage, null, ct);
        var name = Required(input?.Name, 100, "name", "Provide a grade name.");
        await EnsureUniqueGradeNameAsync(name, null, ct);
        var grade = new Grade { Name = name, CreatedBy = _a.UserId };
        _db.Grades.Add(grade);
        Audit("grade.create", grade.Id, name);
        await SaveAsync(ct);
        return Created($"{BaseRoute}/grades/{grade.Id}", new GradeDto(grade.Id, grade.Name));
    }

    public async Task<ApiResult> UpdateGrade(Guid id, GradeInput input, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.Manage, null, ct);
        var name = Required(input?.Name, 100, "name", "Provide a grade name.");
        var grade = await _db.Grades.FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw ApiException.NotFound("Grade");
        await EnsureUniqueGradeNameAsync(name, id, ct);
        grade.Name = name;
        grade.UpdatedBy = _a.UserId;
        Audit("grade.update", grade.Id, name);
        await SaveAsync(ct);
        return NoContent();
    }

    public async Task<ApiResult> DeleteGrade(Guid id, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.Manage, null, ct);
        var grade = await _db.Grades.FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw ApiException.NotFound("Grade");
        if (await _db.ChurchClasses.AnyAsync(x => x.GradeId == id, ct))
            throw ApiException.Conflict("The grade is still used by classes.", "grade_in_use");
        grade.IsDeleted = true;
        grade.UpdatedBy = _a.UserId;
        Audit("grade.delete", grade.Id);
        await SaveAsync(ct);
        return NoContent();
    }

    private async Task EnsureUniqueGradeNameAsync(string name, Guid? excludingId, CancellationToken ct)
    {
        var lowered = name.ToLower();
        var exists = await _db.Grades.AnyAsync(x => x.Name.ToLower() == lowered && (excludingId == null || x.Id != excludingId), ct);
        if (exists) throw ApiException.Conflict("A grade with this name already exists.", "grade_exists");
    }

    // ------------------------------------------------------------ classes
    public async Task<PagedResult<ClassDto>> ListClasses(PageQuery p, Guid? familyId, Guid? gradeId, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.View, null, ct);
        var q = _db.ChurchClasses.AsNoTracking();
        if (familyId.HasValue) q = q.Where(x => x.FamilyId == familyId.Value);
        if (gradeId.HasValue) q = q.Where(x => x.GradeId == gradeId.Value);
        if (!string.IsNullOrWhiteSpace(p.Q)) q = q.Where(x => EF.Functions.Like(x.Name, Text.Like(p.Q!), "\\"));
        q = q.OrderBy(x => x.CreatedAt).ThenBy(x => x.Id);
        return await q.ToPagedAsync(p, x => new ClassDto(x.Id, x.FamilyId, x.GradeId, x.Name), ct);
    }

    public async Task<ClassDto> GetClass(Guid id, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.View, null, ct);
        var item = await _db.ChurchClasses.AsNoTracking().FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw ApiException.NotFound("Class");
        return new ClassDto(item.Id, item.FamilyId, item.GradeId, item.Name);
    }

    public async Task<ApiResult> CreateClass(ClassInput input, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.Manage, null, ct);
        var name = Required(input?.Name, 100, "name", "Provide a class name.");
        if (input is null || !await _db.Families.AnyAsync(x => x.Id == input.FamilyId, ct) || !await _db.Grades.AnyAsync(x => x.Id == input.GradeId, ct))
            throw ApiException.Validation("familyId", "The family and grade must exist.");
        await EnsureUniqueClassNameAsync(input!.FamilyId, input.GradeId, name, null, ct);
        var item = new ChurchClass { FamilyId = input.FamilyId, GradeId = input.GradeId, Name = name, CreatedBy = _a.UserId };
        _db.ChurchClasses.Add(item);
        Audit("class.create", item.Id, name);
        await SaveAsync(ct);
        return Created($"{BaseRoute}/classes/{item.Id}", new ClassDto(item.Id, item.FamilyId, item.GradeId, item.Name));
    }

    public async Task<ApiResult> UpdateClass(Guid id, ClassInput input, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.Manage, null, ct);
        var name = Required(input?.Name, 100, "name", "Provide a class name.");
        var item = await _db.ChurchClasses.FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw ApiException.NotFound("Class");
        if (input is null || item.FamilyId != input.FamilyId || item.GradeId != input.GradeId)
            throw ApiException.Validation("familyId", "The resource identifiers cannot be changed.");
        if (!await _db.Families.AnyAsync(x => x.Id == input.FamilyId, ct) || !await _db.Grades.AnyAsync(x => x.Id == input.GradeId, ct))
            throw ApiException.Validation("familyId", "The family and grade must exist.");
        await EnsureUniqueClassNameAsync(input.FamilyId, input.GradeId, name, id, ct);
        item.Name = name;
        item.UpdatedBy = _a.UserId;
        Audit("class.update", item.Id, name);
        await SaveAsync(ct);
        return NoContent();
    }

    public async Task<ApiResult> DeleteClass(Guid id, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.Manage, null, ct);
        var item = await _db.ChurchClasses.FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw ApiException.NotFound("Class");
        if (await _db.ClassServants.AnyAsync(x => x.ClassId == id, ct) || await _db.StudentClassEnrollments.AnyAsync(x => x.ClassId == id, ct))
            throw ApiException.Conflict("The class still has servants or enrolled students.", "class_in_use");
        item.IsDeleted = true;
        item.UpdatedBy = _a.UserId;
        Audit("class.delete", item.Id);
        await SaveAsync(ct);
        return NoContent();
    }

    private async Task EnsureUniqueClassNameAsync(Guid familyId, Guid gradeId, string name, Guid? excludingId, CancellationToken ct)
    {
        var lowered = name.ToLower();
        var exists = await _db.ChurchClasses.AnyAsync(x => x.FamilyId == familyId && x.GradeId == gradeId
            && x.Name.ToLower() == lowered && (excludingId == null || x.Id != excludingId), ct);
        if (exists) throw ApiException.Conflict("A class with this name already exists for the family and grade.", "class_exists");
    }

    // ------------------------------------------------------------ class servants
    public async Task<ApiResult> AddClassServant(Guid classId, AssignmentInput input, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.Manage, null, ct);
        EnsureAssignmentInput(input);
        if (!await _db.ChurchClasses.AnyAsync(x => x.Id == classId, ct)) throw ApiException.NotFound("Class");
        if (!await _db.Servants.AnyAsync(x => x.Id == input!.TargetId, ct)) throw ApiException.NotFound("Servant");
        var target = input!.TargetId;
        var overlap = await _db.ClassServants.AnyAsync(x => x.ClassId == classId && x.ServantId == target
            && (input.ToDate == null || x.FromDate < input.ToDate)
            && (x.ToDate == null || x.ToDate > input.FromDate), ct);
        if (overlap) throw ApiException.Conflict("The servant already has an overlapping assignment for this class.");
        var row = new ClassServant { ClassId = classId, ServantId = target, FromDate = input.FromDate, ToDate = input.ToDate, CreatedBy = _a.UserId };
        _db.ClassServants.Add(row);
        Audit("class.servant.add", classId, $"{target}@{input.FromDate:yyyy-MM-dd}");
        await SaveAsync(ct);
        return Ok(new CreatedDto(row.Id));
    }

    public async Task<ApiResult> EndClassServant(Guid classId, Guid assignmentId, EndAssignmentInput input, CancellationToken ct)
    {
        await _a.RequirePermissionAsync(ChurchManagementPermissions.Manage, null, ct);
        var row = await _db.ClassServants.FirstOrDefaultAsync(x => x.ClassId == classId && x.Id == assignmentId, ct)
            ?? throw ApiException.NotFound("Assignment");
        EnsureCanEnd(row.FromDate, row.ToDate, input);
        row.ToDate = input!.ToDate;
        row.UpdatedBy = _a.UserId;
        Audit("class.servant.end", classId, $"{assignmentId}@{input.ToDate:yyyy-MM-dd}");
        await SaveAsync(ct);
        return NoContent();
    }
}
