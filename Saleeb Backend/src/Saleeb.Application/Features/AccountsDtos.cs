using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;
using System.Security.Cryptography;

namespace Saleeb.Application.Features;


public sealed record AccountRowDto(Guid Id, string? AccountId, string FullName, string Role, bool Active, string? Email, string? Phone, Guid? FamilyId, string FamilyName, List<string> GroupNames, bool MustChangePassword, DateTime JoinedAt, string? CustomRoleId = null, string? FamilyNameEn = null, List<string>? GroupNamesEn = null);

public sealed record AccountAddressDto(string? Building, string? Street, string? BranchesFrom, string? Landmark, string? Floor, string? Apartment);

public sealed record AccountDetailDto(AccountRowDto Row, string? DisplayName, string? Avatar, DateTime? BirthDate, string? NationalId, List<Guid> GroupIds, string? GuardianName = null, string? GuardianPhone = null, string? ConfessionFather = null, string? ConfessionChurch = null, bool? IsDeacon = null, string? Bio = null, string? FatherPhone = null, string? MotherPhone = null, string? CustomRoleId = null, string? BioEn = null, string? ConfessionFatherEn = null, string? ConfessionChurchEn = null, string? WhatsAppPhone = null, bool? OutsideArea = null, string? RegistrationNotes = null, AccountAddressDto? Address = null, string? ServiceClass = null, string? ServiceClassYear = null, List<string>? Talents = null);

public sealed record CreateAccountRequest([Required] string Role, [Required, StringLength(200, MinimumLength = 3)] string FullName, [Required, RegularExpression(@"^\+?[0-9]{8,15}$", ErrorMessage = "Phone must be 8-15 digits.")] string Phone, [EmailAddress, StringLength(256)] string? Email, [StringLength(64)] string? AccountId, [StringLength(128)] string? Password, [Required] Guid FamilyId, Guid? GroupId, List<Guid>? GroupIds, bool Active = true, [StringLength(200)] string? GuardianName = null, [StringLength(20)] string? GuardianPhone = null, [StringLength(200)] string? ConfessionFather = null, [StringLength(200)] string? ConfessionChurch = null, bool? IsDeacon = null, [StringLength(1000)] string? Bio = null, [StringLength(20)] string? FatherPhone = null, [StringLength(20)] string? MotherPhone = null, string? CustomRoleId = null, [StringLength(32)] string? NationalId = null, [StringLength(1000)] string? BioEn = null, [StringLength(200)] string? ConfessionFatherEn = null, [StringLength(200)] string? ConfessionChurchEn = null, DateTime? BirthDate = null, [RegularExpression(@"^\+?[0-9]{8,15}$", ErrorMessage = "Phone must be 8-15 digits.")] string? WhatsAppPhone = null, bool? OutsideArea = null, [StringLength(500)] string? RegistrationNotes = null, AccountAddressDto? Address = null, [StringLength(160)] string? ServiceClass = null, [StringLength(80)] string? ServiceClassYear = null, List<Guid>? StageIds = null);

public sealed record CreatedAccountDto(Guid Id, string AccountId, string FullName, string Role, string NationalId, string? GeneratedPassword);

public sealed record UpdateAccountRequest([Required, StringLength(200, MinimumLength = 3)] string FullName, [StringLength(200)] string? DisplayName, [RegularExpression(@"^\+?[0-9]{8,15}$", ErrorMessage = "Phone must be 8-15 digits.")] string? Phone, [EmailAddress, StringLength(256)] string? Email, [StringLength(500)] string? Avatar, DateTime? BirthDate, [StringLength(32)] string? NationalId, [StringLength(200)] string? GuardianName = null, [StringLength(20)] string? GuardianPhone = null, [StringLength(200)] string? ConfessionFather = null, [StringLength(200)] string? ConfessionChurch = null, bool? IsDeacon = null, [StringLength(1000)] string? Bio = null, [StringLength(20), RegularExpression(@"^\s*$|^\+?[0-9]{8,15}$", ErrorMessage = "Phone must be 8-15 digits.")] string? FatherPhone = null, [StringLength(20), RegularExpression(@"^\s*$|^\+?[0-9]{8,15}$", ErrorMessage = "Phone must be 8-15 digits.")] string? MotherPhone = null, string? CustomRoleId = null, [StringLength(1000)] string? BioEn = null, [StringLength(200)] string? ConfessionFatherEn = null, [StringLength(200)] string? ConfessionChurchEn = null, [RegularExpression(@"^\+?[0-9]{8,15}$", ErrorMessage = "Phone must be 8-15 digits.")] string? WhatsAppPhone = null, bool? OutsideArea = null, [StringLength(500)] string? RegistrationNotes = null, AccountAddressDto? Address = null, [StringLength(160)] string? ServiceClass = null, [StringLength(80)] string? ServiceClassYear = null, List<string>? Talents = null);

public sealed record PendingStudentRegistrationDto(Guid Id, string FullName, string Phone, string? NationalId, DateTime JoinedAt, Guid FamilyId, string FamilyName, Guid StageId, string StageName, Guid GroupId, string GroupName, string? GuardianName, string? GuardianPhone, string? FatherPhone, string? MotherPhone, string? ConfessionFather, string? ConfessionChurch, bool IsDeacon, bool OutsideArea, string? WhatsAppPhone, string? RegistrationNotes, string? FamilyNameEn = null, string? StageNameEn = null, string? GroupNameEn = null);
public sealed record RegistrationReviewRequest([Required] bool Approve, [StringLength(500)] string? RejectionReason = null);

public sealed record StatusRequest(bool Active);

public sealed record TempPasswordDto(string TemporaryPassword);

public sealed record SetPasswordRequest([Required, StringLength(128)] string Password);
public sealed record AccountHistoryDto(Guid Id, DateTime At, string Action, Guid? ActorId, string ActorName, Guid? TargetId, string TargetName, string TargetAccountId, string TargetRole, string? Detail);

public sealed record ReassignRequest([Required, MinLength(1), MaxLength(200)] List<Guid> StudentIds, [Required] Guid GroupId);

public sealed record CopyLogRequest([Required, MinLength(1), MaxLength(500)] List<Guid> Ids, [StringLength(20)] string? Format, bool Sensitive);

/// <summary>One untrusted import row. All values remain strings until validated by the application service.</summary>
public sealed record UserImportRowInput(int RowNumber, string? Role, string? FullName, string? Phone, string? Email, string? AccountId, string? Password, string? FamilyId, string? GroupIds, string? Active, string? GuardianName, string? GuardianPhone, string? BirthDate, string? WhatsAppPhone, string? IsDeacon, string? OutsideArea, string? RegistrationNotes, string? ServiceClass, string? ServiceClassYear, string? StageIds, string? FatherPhone = null, string? MotherPhone = null);
public sealed record UserImportPreviewRowDto(int RowNumber, string FullName, string Role, string Phone, bool IsValid, List<string> Errors);
public sealed record UserImportPreviewDto(int TotalRows, int ValidRows, int InvalidRows, List<UserImportPreviewRowDto> Rows);
public sealed record UserImportErrorDto(int RowNumber, string FullName, string Role, string Phone, string? Email, List<string> Errors);
public sealed record UserImportResultDto(int Imported, int Failed, List<UserImportErrorDto> Errors);

/// <summary>Real-data export request; the API enforces system-admin-only access before servicing it.</summary>
public sealed record UserDataExportRequest(List<string> Fields, string Format = "csv", Guid? FamilyId = null, Guid? StageId = null, Guid? GroupId = null, string? Role = null, string? Status = null);
public sealed record UserDataExportRow(Dictionary<string, string?> Values);
