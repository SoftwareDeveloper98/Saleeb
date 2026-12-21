using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Security.Cryptography;
using System.Text;
using Microsoft.AspNetCore.Identity;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.Tokens;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Security;

public sealed class TokenService : ITokenService
{
    private readonly JwtOptions _o;
    public TokenService(IOptions<JwtOptions> o) { _o = o.Value; }
    public int AccessSeconds => _o.AccessMinutes * 60;
    public int RefreshDays => _o.RefreshDays;

    public string CreateAccessToken(User user)
    {
        var claims = new List<Claim>
        {
            new(JwtRegisteredClaimNames.Sub, user.Id.ToString()),
            new(ClaimTypes.Role, user.Role),
            new("cv", user.CredentialVersion.ToString()),
            new(JwtRegisteredClaimNames.Jti, Guid.NewGuid().ToString("N")),
        };
        var key = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(_o.SigningKey));
        var jwt = new JwtSecurityToken(_o.Issuer, _o.Audience, claims, DateTime.UtcNow.AddSeconds(-5), DateTime.UtcNow.AddMinutes(_o.AccessMinutes), new SigningCredentials(key, SecurityAlgorithms.HmacSha256));
        return new JwtSecurityTokenHandler().WriteToken(jwt);
    }

    public (string token, string hash) NewRefreshToken()
    {
        var t = Convert.ToBase64String(RandomNumberGenerator.GetBytes(48)).Replace('+', '-').Replace('/', '_').TrimEnd('=');
        return (t, Hash(t));
    }

    public string Hash(string token) => Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(token)));
}


public sealed class PasswordService : IPasswordService
{
    private readonly PasswordHasher<User> _h = new();
    private static readonly User Dummy = new();
    public string Hash(string password) => _h.HashPassword(Dummy, password);
    public bool Verify(string hash, string password) => !string.IsNullOrEmpty(hash) && _h.VerifyHashedPassword(Dummy, hash, password) != PasswordVerificationResult.Failed;
    /// <summary>Client and server require at least 8 characters with a letter and a digit (Validators.passwordIssue in Saleeb App mirrors this rule).</summary>
    public void Validate(string password)
    {
        if (string.IsNullOrEmpty(password) || password.Length < 8) throw ApiException.Validation("password", "Password must be at least 8 characters.");
        if (!password.Any(char.IsLetter) || !password.Any(char.IsDigit)) throw ApiException.Validation("password", "Password must contain letters and digits.");
    }
}


public sealed class QrTokenService : IQrTokenService
{
    private readonly byte[] _key;
    public QrTokenService(IConfiguration cfg)
    {
        var secret = cfg["Qr:Secret"];
        if (string.IsNullOrWhiteSpace(secret)) secret = cfg["Jwt:SigningKey"] + "|qr";
        _key = SHA256.HashData(Encoding.UTF8.GetBytes(secret));
    }

    public string Issue(Guid studentId, DateTime nowUtc)
    {
        var iat = new DateTimeOffset(nowUtc).ToUnixTimeSeconds();
        var nonce = Convert.ToHexString(RandomNumberGenerator.GetBytes(6)).ToLowerInvariant();
        var payload = $"{studentId:N}.{iat}.{nonce}";
        return payload + "." + Sign(payload);
    }

    public Guid Verify(string token, int validitySeconds, DateTime nowUtc)
    {
        var p = (token ?? "").Split('.');
        if (p.Length != 4 || !Guid.TryParseExact(p[0], "N", out var id) || !long.TryParse(p[1], out var iat)) throw ApiException.Validation("token", "Invalid QR code.");
        var payload = $"{p[0]}.{p[1]}.{p[2]}";
        if (!CryptographicOperations.FixedTimeEquals(Encoding.ASCII.GetBytes(Sign(payload)), Encoding.ASCII.GetBytes(p[3]))) throw ApiException.Validation("token", "Invalid QR code.");
        var age = new DateTimeOffset(nowUtc).ToUnixTimeSeconds() - iat;
        if (age > validitySeconds || age < -30) throw new ApiException(400, "qr_expired", "The QR code has expired. Ask the student to refresh it.");
        return id;
    }

    private string Sign(string payload) => Convert.ToHexString(HMACSHA256.HashData(_key, Encoding.UTF8.GetBytes(payload))).ToLowerInvariant();
}

