using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;

namespace Saleeb.Application.Features;


public sealed record LoginRequest([Required, StringLength(256)] string Identifier, [Required, StringLength(128)] string Password, [StringLength(100)] string? DeviceId);

public sealed record RegisterRequest([Required, StringLength(200, MinimumLength = 3)] string FullName, [Required, RegularExpression(@"^\+?[0-9]{8,15}$", ErrorMessage = "Phone must be 8-15 digits.")] string Phone, [Required, StringLength(128)] string Password, [Required] Guid GradeId, [StringLength(32)] string? NationalId = null);

public sealed record RefreshRequest([Required] string RefreshToken, [StringLength(100)] string? DeviceId);

public sealed record ChangePasswordRequest([Required] string Current, [Required] string Next, [Required] string Confirm);

public sealed record AuthResponse(AppUserDto User, string AccessToken, string RefreshToken, int ExpiresIn);

/// <summary>Starts a self-service password recovery: the server issues a 6-digit code valid for 10 minutes (5 attempts). The response never reveals whether the account exists; `code` is only populated in demo/testing environments (always 123456).</summary>
public sealed record RecoveryRequestDto([Required, StringLength(256, MinimumLength = 1)] string Identifier);

/// <summary>Completes a self-service password recovery with the emailed/communicated 6-digit code and the new password.</summary>
public sealed record RecoveryConfirmRequest([Required, StringLength(256, MinimumLength = 1)] string Identifier, [Required, RegularExpression(@"^\d{6}$", ErrorMessage = "Code must be 6 digits.")] string Code, [Required, StringLength(128, MinimumLength = 1)] string NewPassword);

/// <summary>Recovery code envelope. `code` is null in production (the code is only delivered out-of-band / in demo builds) and "123456" in demo/testing.</summary>
public sealed record RecoveryCodeDto(string? Code);

/// <summary>Runtime switch deciding whether recovery codes are echoed back (demo/testing) or kept out-of-band (production), and whether legacy login identifiers (phone/email/username/legacy code) are still accepted alongside the National ID (development/testing only).</summary>
public sealed record RecoveryOptions(bool DemoMode, bool AllowLegacyIdentifiers = false);

/// <summary>Universal personal QR code for any signed-in account (role-independent).</summary>
public sealed record UserQrDto(Guid UserId, string Role, string FullName, string? NationalId, string Payload, DateTime IssuedAt, DateTime ExpiresAt);
