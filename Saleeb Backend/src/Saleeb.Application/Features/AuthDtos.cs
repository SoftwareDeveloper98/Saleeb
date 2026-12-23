using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;

namespace Saleeb.Application.Features;


public sealed record LoginRequest([Required, RegularExpression(@"^\d{14}$", ErrorMessage = "National ID must be 14 digits.")] string NationalId, [Required, StringLength(128)] string Password, [StringLength(100)] string? DeviceId);

public sealed record RegisterRequest(
    [Required, StringLength(200, MinimumLength = 3)] string FullName,
    [Required, RegularExpression(@"^\+?[0-9]{8,15}$", ErrorMessage = "Phone must be 8-15 digits.")] string Phone,
    [Required, StringLength(128)] string Password,
    [Required] Guid GradeId,
    [Required] Guid? EgyptianFootballTeamId,
    [Required] Guid? InternationalFootballTeamId,
    [Required, RegularExpression(@"^\d{14}$", ErrorMessage = "National ID must be 14 digits.")] string NationalId,
    [Required, StringLength(200, MinimumLength = 2)] string ConfessionFather,
    [Required, StringLength(200, MinimumLength = 2)] string ConfessionChurch,
    [Required] bool? IsDeacon,
    [Required] bool? OutsideArea,
    [RegularExpression(@"^\+?[0-9]{8,15}$", ErrorMessage = "Phone must be 8-15 digits.")] string? WhatsAppPhone = null,
    [StringLength(500)] string? RegistrationNotes = null,
    Guid? GroupId = null,
    [StringLength(32)] string? AcceptedLegalVersion = null,
    [RegularExpression(@"^\d{4}-\d{2}-\d{2}$", ErrorMessage = "Birth date must use yyyy-MM-dd.")] string? BirthDate = null,
    [StringLength(200)] string? GuardianName = null,
    [RegularExpression(@"^\+?[0-9]{8,15}$", ErrorMessage = "Guardian phone must be 8-15 digits.")] string? GuardianPhone = null,
    bool? GuardianConsent = null,
    [RegularExpression(@"^\s*$|^\+?[0-9]{8,15}$", ErrorMessage = "Phone must be 8-15 digits.")] string? FatherPhone = null,
    [RegularExpression(@"^\s*$|^\+?[0-9]{8,15}$", ErrorMessage = "Phone must be 8-15 digits.")] string? MotherPhone = null);

public sealed record RegistrationSubmittedDto(Guid Id, string FullName, string NationalId, string Status);
public sealed record GroupOption(Guid Id, string Name, string? NameEn = null);

public sealed record FootballTeamOption(Guid Id, string Name, string Country, string Kind, string NameAr, string CountryAr, string LogoUrl);

public sealed record RefreshRequest([Required] string RefreshToken, [StringLength(100)] string? DeviceId);

public sealed record ChangePasswordRequest([Required] string Current, [Required] string Next, [Required] string Confirm);

public sealed record AuthResponse(AppUserDto User, string AccessToken, string RefreshToken, int ExpiresIn);

/// <summary>Starts a self-service password recovery: the server issues a 6-digit code valid for 10 minutes (5 attempts). The response never reveals whether the account exists; `code` is only populated in demo/testing environments (always 123456).</summary>
public sealed record RecoveryRequestDto([Required, StringLength(256, MinimumLength = 1)] string Identifier);

/// <summary>Completes a self-service password recovery with the emailed/communicated 6-digit code and the new password.</summary>
public sealed record RecoveryConfirmRequest([Required, StringLength(256, MinimumLength = 1)] string Identifier, [Required, RegularExpression(@"^\d{6}$", ErrorMessage = "Code must be 6 digits.")] string Code, [Required, StringLength(128, MinimumLength = 1)] string NewPassword);

/// <summary>Recovery code envelope. `code` is null in production (the code is only delivered out-of-band / in demo builds) and "123456" in demo/testing.</summary>
public sealed record RecoveryCodeDto(string? Code);

/// <summary>
/// Runtime compatibility switches. <c>AllowLegacyIdentifiers</c> lets password recovery locate an account by
/// phone/email/username in Development/Testing only (never for login). <c>AllowLegacyRegistration</c> keeps the
/// pre-approval direct-activation registration response (201 + session) for older clients that omit
/// <c>groupId</c> in Development/Testing only; production always requires a class and returns a pending receipt.
/// </summary>
public sealed record RecoveryOptions(bool DemoMode, bool AllowLegacyIdentifiers = false, bool AllowLegacyRegistration = false);

/// <summary>Universal personal QR code for any signed-in account (role-independent).</summary>
public sealed record UserQrDto(Guid UserId, string Role, string FullName, string? NationalId, string Payload, DateTime IssuedAt, DateTime ExpiresAt);
