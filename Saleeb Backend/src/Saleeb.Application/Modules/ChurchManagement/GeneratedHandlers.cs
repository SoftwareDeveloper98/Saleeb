using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Features.ChurchManagement;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;
using Saleeb.Domain;
using Saleeb.Application.Modules.ChurchManagement;

namespace Saleeb.Application.Modules.ChurchManagement;

public sealed record ChurchClassListGradesRequest(PageQuery p) : IRequest<PagedResult<GradeDto>>;
public sealed class ChurchClassListGradesHandler(ChurchClassOperations ops) : IRequestHandler<ChurchClassListGradesRequest, PagedResult<GradeDto>>
{
    public Task<PagedResult<GradeDto>> Handle(ChurchClassListGradesRequest request, CancellationToken ct) => ops.ListGrades(request.p, ct);
}

public sealed record ChurchClassGetGradeRequest(Guid id) : IRequest<GradeDto>;
public sealed class ChurchClassGetGradeHandler(ChurchClassOperations ops) : IRequestHandler<ChurchClassGetGradeRequest, GradeDto>
{
    public Task<GradeDto> Handle(ChurchClassGetGradeRequest request, CancellationToken ct) => ops.GetGrade(request.id, ct);
}

public sealed record ChurchClassCreateGradeRequest(GradeInput input) : IRequest<ApiResult>;
public sealed class ChurchClassCreateGradeHandler(ChurchClassOperations ops) : IRequestHandler<ChurchClassCreateGradeRequest, ApiResult>
{
    public Task<ApiResult> Handle(ChurchClassCreateGradeRequest request, CancellationToken ct) => ops.CreateGrade(request.input, ct);
}

public sealed record ChurchClassUpdateGradeRequest(Guid id, GradeInput input) : IRequest<ApiResult>;
public sealed class ChurchClassUpdateGradeHandler(ChurchClassOperations ops) : IRequestHandler<ChurchClassUpdateGradeRequest, ApiResult>
{
    public Task<ApiResult> Handle(ChurchClassUpdateGradeRequest request, CancellationToken ct) => ops.UpdateGrade(request.id, request.input, ct);
}

public sealed record ChurchClassDeleteGradeRequest(Guid id) : IRequest<ApiResult>;
public sealed class ChurchClassDeleteGradeHandler(ChurchClassOperations ops) : IRequestHandler<ChurchClassDeleteGradeRequest, ApiResult>
{
    public Task<ApiResult> Handle(ChurchClassDeleteGradeRequest request, CancellationToken ct) => ops.DeleteGrade(request.id, ct);
}

public sealed record ChurchClassListClassesRequest(PageQuery p, Guid? familyId, Guid? gradeId) : IRequest<PagedResult<ClassDto>>;
public sealed class ChurchClassListClassesHandler(ChurchClassOperations ops) : IRequestHandler<ChurchClassListClassesRequest, PagedResult<ClassDto>>
{
    public Task<PagedResult<ClassDto>> Handle(ChurchClassListClassesRequest request, CancellationToken ct) => ops.ListClasses(request.p, request.familyId, request.gradeId, ct);
}

public sealed record ChurchClassGetClassRequest(Guid id) : IRequest<ClassDto>;
public sealed class ChurchClassGetClassHandler(ChurchClassOperations ops) : IRequestHandler<ChurchClassGetClassRequest, ClassDto>
{
    public Task<ClassDto> Handle(ChurchClassGetClassRequest request, CancellationToken ct) => ops.GetClass(request.id, ct);
}

public sealed record ChurchClassCreateClassRequest(ClassInput input) : IRequest<ApiResult>;
public sealed class ChurchClassCreateClassHandler(ChurchClassOperations ops) : IRequestHandler<ChurchClassCreateClassRequest, ApiResult>
{
    public Task<ApiResult> Handle(ChurchClassCreateClassRequest request, CancellationToken ct) => ops.CreateClass(request.input, ct);
}

public sealed record ChurchClassUpdateClassRequest(Guid id, ClassInput input) : IRequest<ApiResult>;
public sealed class ChurchClassUpdateClassHandler(ChurchClassOperations ops) : IRequestHandler<ChurchClassUpdateClassRequest, ApiResult>
{
    public Task<ApiResult> Handle(ChurchClassUpdateClassRequest request, CancellationToken ct) => ops.UpdateClass(request.id, request.input, ct);
}

public sealed record ChurchClassDeleteClassRequest(Guid id) : IRequest<ApiResult>;
public sealed class ChurchClassDeleteClassHandler(ChurchClassOperations ops) : IRequestHandler<ChurchClassDeleteClassRequest, ApiResult>
{
    public Task<ApiResult> Handle(ChurchClassDeleteClassRequest request, CancellationToken ct) => ops.DeleteClass(request.id, ct);
}

public sealed record ChurchClassAddClassServantRequest(Guid classId, AssignmentInput input) : IRequest<ApiResult>;
public sealed class ChurchClassAddClassServantHandler(ChurchClassOperations ops) : IRequestHandler<ChurchClassAddClassServantRequest, ApiResult>
{
    public Task<ApiResult> Handle(ChurchClassAddClassServantRequest request, CancellationToken ct) => ops.AddClassServant(request.classId, request.input, ct);
}

public sealed record ChurchClassEndClassServantRequest(Guid classId, Guid assignmentId, EndAssignmentInput input) : IRequest<ApiResult>;
public sealed class ChurchClassEndClassServantHandler(ChurchClassOperations ops) : IRequestHandler<ChurchClassEndClassServantRequest, ApiResult>
{
    public Task<ApiResult> Handle(ChurchClassEndClassServantRequest request, CancellationToken ct) => ops.EndClassServant(request.classId, request.assignmentId, request.input, ct);
}

public sealed record StudentRegistryListGuardiansRequest(PageQuery p) : IRequest<PagedResult<GuardianDto>>;
public sealed class StudentRegistryListGuardiansHandler(StudentRegistryOperations ops) : IRequestHandler<StudentRegistryListGuardiansRequest, PagedResult<GuardianDto>>
{
    public Task<PagedResult<GuardianDto>> Handle(StudentRegistryListGuardiansRequest request, CancellationToken ct) => ops.ListGuardians(request.p, ct);
}

public sealed record StudentRegistryGetGuardianRequest(Guid id) : IRequest<GuardianDto>;
public sealed class StudentRegistryGetGuardianHandler(StudentRegistryOperations ops) : IRequestHandler<StudentRegistryGetGuardianRequest, GuardianDto>
{
    public Task<GuardianDto> Handle(StudentRegistryGetGuardianRequest request, CancellationToken ct) => ops.GetGuardian(request.id, ct);
}

public sealed record StudentRegistryCreateGuardianRequest(GuardianInput input) : IRequest<ApiResult>;
public sealed class StudentRegistryCreateGuardianHandler(StudentRegistryOperations ops) : IRequestHandler<StudentRegistryCreateGuardianRequest, ApiResult>
{
    public Task<ApiResult> Handle(StudentRegistryCreateGuardianRequest request, CancellationToken ct) => ops.CreateGuardian(request.input, ct);
}

public sealed record StudentRegistryUpdateGuardianRequest(Guid id, GuardianInput input) : IRequest<ApiResult>;
public sealed class StudentRegistryUpdateGuardianHandler(StudentRegistryOperations ops) : IRequestHandler<StudentRegistryUpdateGuardianRequest, ApiResult>
{
    public Task<ApiResult> Handle(StudentRegistryUpdateGuardianRequest request, CancellationToken ct) => ops.UpdateGuardian(request.id, request.input, ct);
}

public sealed record StudentRegistryDeleteGuardianRequest(Guid id) : IRequest<ApiResult>;
public sealed class StudentRegistryDeleteGuardianHandler(StudentRegistryOperations ops) : IRequestHandler<StudentRegistryDeleteGuardianRequest, ApiResult>
{
    public Task<ApiResult> Handle(StudentRegistryDeleteGuardianRequest request, CancellationToken ct) => ops.DeleteGuardian(request.id, ct);
}

public sealed record StudentRegistryListServantsRequest(PageQuery p) : IRequest<PagedResult<ServantDto>>;
public sealed class StudentRegistryListServantsHandler(StudentRegistryOperations ops) : IRequestHandler<StudentRegistryListServantsRequest, PagedResult<ServantDto>>
{
    public Task<PagedResult<ServantDto>> Handle(StudentRegistryListServantsRequest request, CancellationToken ct) => ops.ListServants(request.p, ct);
}

public sealed record StudentRegistryGetServantRequest(Guid id) : IRequest<ServantDto>;
public sealed class StudentRegistryGetServantHandler(StudentRegistryOperations ops) : IRequestHandler<StudentRegistryGetServantRequest, ServantDto>
{
    public Task<ServantDto> Handle(StudentRegistryGetServantRequest request, CancellationToken ct) => ops.GetServant(request.id, ct);
}

public sealed record StudentRegistryCreateServantRequest(ServantInput input) : IRequest<ApiResult>;
public sealed class StudentRegistryCreateServantHandler(StudentRegistryOperations ops) : IRequestHandler<StudentRegistryCreateServantRequest, ApiResult>
{
    public Task<ApiResult> Handle(StudentRegistryCreateServantRequest request, CancellationToken ct) => ops.CreateServant(request.input, ct);
}

public sealed record StudentRegistryDeleteServantRequest(Guid id) : IRequest<ApiResult>;
public sealed class StudentRegistryDeleteServantHandler(StudentRegistryOperations ops) : IRequestHandler<StudentRegistryDeleteServantRequest, ApiResult>
{
    public Task<ApiResult> Handle(StudentRegistryDeleteServantRequest request, CancellationToken ct) => ops.DeleteServant(request.id, ct);
}

public sealed record StudentRegistryListStudentsRequest(PageQuery p, string? search, Guid? familyId, Guid? classId, Guid? servantId) : IRequest<PagedResult<StudentDto>>;
public sealed class StudentRegistryListStudentsHandler(StudentRegistryOperations ops) : IRequestHandler<StudentRegistryListStudentsRequest, PagedResult<StudentDto>>
{
    public Task<PagedResult<StudentDto>> Handle(StudentRegistryListStudentsRequest request, CancellationToken ct) => ops.ListStudents(request.p, request.search, request.familyId, request.classId, request.servantId, ct);
}

public sealed record StudentRegistryGetStudentRequest(Guid id) : IRequest<StudentDto>;
public sealed class StudentRegistryGetStudentHandler(StudentRegistryOperations ops) : IRequestHandler<StudentRegistryGetStudentRequest, StudentDto>
{
    public Task<StudentDto> Handle(StudentRegistryGetStudentRequest request, CancellationToken ct) => ops.GetStudent(request.id, ct);
}

public sealed record StudentRegistryCreateStudentRequest(StudentInput input) : IRequest<ApiResult>;
public sealed class StudentRegistryCreateStudentHandler(StudentRegistryOperations ops) : IRequestHandler<StudentRegistryCreateStudentRequest, ApiResult>
{
    public Task<ApiResult> Handle(StudentRegistryCreateStudentRequest request, CancellationToken ct) => ops.CreateStudent(request.input, ct);
}

public sealed record StudentRegistryUpdateStudentRequest(Guid id, StudentInput input) : IRequest<ApiResult>;
public sealed class StudentRegistryUpdateStudentHandler(StudentRegistryOperations ops) : IRequestHandler<StudentRegistryUpdateStudentRequest, ApiResult>
{
    public Task<ApiResult> Handle(StudentRegistryUpdateStudentRequest request, CancellationToken ct) => ops.UpdateStudent(request.id, request.input, ct);
}

public sealed record StudentRegistryDeleteStudentRequest(Guid id) : IRequest<ApiResult>;
public sealed class StudentRegistryDeleteStudentHandler(StudentRegistryOperations ops) : IRequestHandler<StudentRegistryDeleteStudentRequest, ApiResult>
{
    public Task<ApiResult> Handle(StudentRegistryDeleteStudentRequest request, CancellationToken ct) => ops.DeleteStudent(request.id, ct);
}

public sealed record StudentRegistrySetParentRequest(Guid studentId, ParentInput input) : IRequest<ApiResult>;
public sealed class StudentRegistrySetParentHandler(StudentRegistryOperations ops) : IRequestHandler<StudentRegistrySetParentRequest, ApiResult>
{
    public Task<ApiResult> Handle(StudentRegistrySetParentRequest request, CancellationToken ct) => ops.SetParent(request.studentId, request.input, ct);
}

public sealed record StudentRegistryGetPrivateInfoRequest(Guid studentId) : IRequest<PrivateStudentInput?>;
public sealed class StudentRegistryGetPrivateInfoHandler(StudentRegistryOperations ops) : IRequestHandler<StudentRegistryGetPrivateInfoRequest, PrivateStudentInput?>
{
    public Task<PrivateStudentInput?> Handle(StudentRegistryGetPrivateInfoRequest request, CancellationToken ct) => ops.GetPrivateInfo(request.studentId, ct);
}

public sealed record StudentRegistrySetPrivateInfoRequest(Guid studentId, PrivateStudentInput input) : IRequest<ApiResult>;
public sealed class StudentRegistrySetPrivateInfoHandler(StudentRegistryOperations ops) : IRequestHandler<StudentRegistrySetPrivateInfoRequest, ApiResult>
{
    public Task<ApiResult> Handle(StudentRegistrySetPrivateInfoRequest request, CancellationToken ct) => ops.SetPrivateInfo(request.studentId, request.input, ct);
}

public sealed record StudentRegistryAddFamilyAssignmentRequest(Guid studentId, AssignmentInput input) : IRequest<ApiResult>;
public sealed class StudentRegistryAddFamilyAssignmentHandler(StudentRegistryOperations ops) : IRequestHandler<StudentRegistryAddFamilyAssignmentRequest, ApiResult>
{
    public Task<ApiResult> Handle(StudentRegistryAddFamilyAssignmentRequest request, CancellationToken ct) => ops.AddFamilyAssignment(request.studentId, request.input, ct);
}

public sealed record StudentRegistryEndFamilyAssignmentRequest(Guid studentId, Guid assignmentId, EndAssignmentInput input) : IRequest<ApiResult>;
public sealed class StudentRegistryEndFamilyAssignmentHandler(StudentRegistryOperations ops) : IRequestHandler<StudentRegistryEndFamilyAssignmentRequest, ApiResult>
{
    public Task<ApiResult> Handle(StudentRegistryEndFamilyAssignmentRequest request, CancellationToken ct) => ops.EndFamilyAssignment(request.studentId, request.assignmentId, request.input, ct);
}

public sealed record StudentRegistryAddServantAssignmentRequest(Guid studentId, AssignmentInput input) : IRequest<ApiResult>;
public sealed class StudentRegistryAddServantAssignmentHandler(StudentRegistryOperations ops) : IRequestHandler<StudentRegistryAddServantAssignmentRequest, ApiResult>
{
    public Task<ApiResult> Handle(StudentRegistryAddServantAssignmentRequest request, CancellationToken ct) => ops.AddServantAssignment(request.studentId, request.input, ct);
}

public sealed record StudentRegistryEndServantAssignmentRequest(Guid studentId, Guid assignmentId, EndAssignmentInput input) : IRequest<ApiResult>;
public sealed class StudentRegistryEndServantAssignmentHandler(StudentRegistryOperations ops) : IRequestHandler<StudentRegistryEndServantAssignmentRequest, ApiResult>
{
    public Task<ApiResult> Handle(StudentRegistryEndServantAssignmentRequest request, CancellationToken ct) => ops.EndServantAssignment(request.studentId, request.assignmentId, request.input, ct);
}

public sealed record StudentRegistryAddEnrollmentRequest(Guid studentId, AssignmentInput input) : IRequest<ApiResult>;
public sealed class StudentRegistryAddEnrollmentHandler(StudentRegistryOperations ops) : IRequestHandler<StudentRegistryAddEnrollmentRequest, ApiResult>
{
    public Task<ApiResult> Handle(StudentRegistryAddEnrollmentRequest request, CancellationToken ct) => ops.AddEnrollment(request.studentId, request.input, ct);
}

public sealed record StudentRegistryEndEnrollmentRequest(Guid studentId, Guid assignmentId, EndAssignmentInput input) : IRequest<ApiResult>;
public sealed class StudentRegistryEndEnrollmentHandler(StudentRegistryOperations ops) : IRequestHandler<StudentRegistryEndEnrollmentRequest, ApiResult>
{
    public Task<ApiResult> Handle(StudentRegistryEndEnrollmentRequest request, CancellationToken ct) => ops.EndEnrollment(request.studentId, request.assignmentId, request.input, ct);
}
