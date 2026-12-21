using Microsoft.EntityFrameworkCore;

namespace Saleeb.Application.Features;


public sealed record StudentRowDto(Guid Id, string Name, string GradeName, string ClassName, int Balance, string? Avatar, string? StageNameEn = null, string? GroupNameEn = null);

public sealed record StudentDetailDto(StudentRowDto Row, string FamilyName, DateTime? BirthDate, int Present, int Absent, bool CanAwardPoints, string? FamilyNameEn = null);
