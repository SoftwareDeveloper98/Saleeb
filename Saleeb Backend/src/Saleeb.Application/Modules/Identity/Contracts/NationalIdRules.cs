using Microsoft.EntityFrameworkCore;

namespace Saleeb.Application.Modules.Identity.Contracts;

/// <summary>Validation and generation rules for the 14-digit National ID used as the login identifier.</summary>
public static class NationalIdRules
{
    public const string Pattern = @"^\d{14}$";

    public static bool IsValid(string? value) => !string.IsNullOrWhiteSpace(value) && System.Text.RegularExpressions.Regex.IsMatch(value.Trim(), Pattern);

    public static string Generate()
    {
        var tail = System.Security.Cryptography.RandomNumberGenerator.GetInt32(0, 1_000_000_000).ToString("D9")
            + System.Security.Cryptography.RandomNumberGenerator.GetInt32(0, 10_000).ToString("D4");
        return "3" + tail; // 14 digits, 2000s century prefix
    }

    /// <summary>Returns the supplied National ID when valid and free, otherwise generates a unique one (retried up to 50 times).</summary>
    public static async Task<string> ResolveNewAsync(IQueryable<User> users, string? supplied, CancellationToken ct)
    {
        if (!string.IsNullOrWhiteSpace(supplied))
        {
            var nid = supplied.Trim();
            if (!IsValid(nid)) throw ApiException.Validation("nationalId", "National ID must be 14 digits.");
            if (await users.AnyAsync(u => u.NationalId == nid, ct)) throw ApiException.Conflict("This National ID is already registered.", "duplicate_national_id");
            return nid;
        }
        for (var attempt = 0; attempt < 50; attempt++)
        {
            var nid = Generate();
            if (!await users.AnyAsync(u => u.NationalId == nid, ct)) return nid;
        }
        throw new InvalidOperationException("Unable to generate a unique National ID.");
    }
}
