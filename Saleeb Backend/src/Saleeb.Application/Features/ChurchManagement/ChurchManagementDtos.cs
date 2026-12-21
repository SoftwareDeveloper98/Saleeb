namespace Saleeb.Application.Features.ChurchManagement;

// Contracts ported from Backend 2's Church Management module. Integer identifiers became GUIDs and the
// redundant per-church key was dropped (one deployment serves one church, see docs/CHURCH_MANAGEMENT.md).

public sealed record GradeInput(string Name);
public sealed record GradeDto(Guid Id, string Name);

public sealed record ClassInput(Guid FamilyId, Guid GradeId, string Name);
public sealed record ClassDto(Guid Id, Guid FamilyId, Guid GradeId, string Name);

public sealed record GuardianInput(string FullName, string PhoneNumber);
public sealed record GuardianDto(Guid Id, string FullName, string PhoneNumber);

public sealed record ServantInput(Guid UserId);
public sealed record ServantDto(Guid Id, Guid UserId);

public sealed record StudentInput(string StudentCode, string FullName, string PhoneNumber, Guid? UserId);
public sealed record StudentDto(Guid Id, string StudentCode, string FullName, string PhoneNumber, Guid? UserId);

/// <summary>Assignment period: <c>fromDate</c> is inclusive, <c>toDate</c> is exclusive and null while active.</summary>
public sealed record AssignmentInput(Guid TargetId, DateOnly FromDate, DateOnly? ToDate);
public sealed record EndAssignmentInput(DateOnly ToDate);
public sealed record ParentInput(Guid GuardianId, string Relationship);
public sealed record PrivateStudentInput(string? Address, DateOnly? BirthDate, string? ConfessionFatherName);
