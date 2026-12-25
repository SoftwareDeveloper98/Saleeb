using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Logging;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Modules.Identity.Contracts;
using Saleeb.Domain;
using Saleeb.Application.Features;

namespace Saleeb.Infrastructure.Persistence;

/// <summary>How the demo data set treats rows that already exist in the database (<c>Seed:DemoDataMode</c>).</summary>
public enum DemoSeedMode
{
    /// <summary>Insert missing seed rows and update existing seed rows to the values in the seed files (default).</summary>
    Sync,
    /// <summary>Insert missing seed rows only; rows that already exist keep the values edited in the app.</summary>
    InsertMissing,
}

/// <summary>
/// Seeds (1) the bootstrap administrator from configuration (never from source) and (2) the optional demo data set (see <see cref="DemoSeed"/>) when Seed:DemoData=true.
/// The demo set runs on every start (not only on an empty database), so changes to the seed files reach the tables:
/// missing rows are inserted and, with Seed:DemoDataMode=Sync (default), existing seed rows are updated. Rows created in the app are never touched or deleted.
/// The demo set covers all five user types, including its own demo admin ADM-1001.
/// Credentials come from Seed:Admin* / Seed:DemoPassword (user secrets or environment variables) — nothing secret lives in the repository.
/// </summary>
public static class Seeder
{
    public static async Task RunAsync(AppDbContext db, IPasswordService pw, IConfiguration cfg, ILogger log)
    {
        var phone = cfg["Seed:AdminPhone"]; var pass = cfg["Seed:AdminPassword"];
        var adminNationalId = cfg["Seed:AdminNationalId"];
        if (!string.IsNullOrWhiteSpace(phone) && !string.IsNullOrWhiteSpace(pass) && !NationalIdRules.IsValid(adminNationalId))
            throw new InvalidOperationException("Seed:AdminNationalId must be configured as a 14-digit National ID.");
        if (!string.IsNullOrWhiteSpace(phone) && !string.IsNullOrWhiteSpace(pass) && !await db.Users.AnyAsync(u => u.Role == Roles.Admin && u.LegacyCode == null))
        {
            db.Users.Add(new User { Role = Roles.Admin, FullName = cfg["Seed:AdminName"] ?? "Administrator", DisplayName = cfg["Seed:AdminName"] ?? "Administrator", Phone = phone, NationalId = adminNationalId, Username = "admin", PasswordHash = pw.Hash(pass), Status = "active" });
            await db.SaveChangesAsync();
            log.LogInformation("Initial administrator created ({Phone}).", phone);
        }
        // Existing bootstrap accounts are backfilled with the configured National ID, never their phone number.
        var adminNid = adminNationalId;
        if (!string.IsNullOrWhiteSpace(phone) && !string.IsNullOrWhiteSpace(adminNid))
        {
            var bootAdmin = await db.Users.FirstOrDefaultAsync(u => u.Role == Roles.Admin && u.LegacyCode == null);
            if (bootAdmin != null && !NationalIdRules.IsValid(bootAdmin.NationalId)
                && !await db.Users.AnyAsync(x => x.NationalId == adminNid && x.Id != bootAdmin.Id))
            {
                bootAdmin.NationalId = adminNid;
                await db.SaveChangesAsync();
                log.LogInformation("Bootstrap administrator National ID initialised from configuration.");
            }
        }
        // Seed:ResetPasswords=true keeps the configured passwords authoritative: the bootstrap admin and every demo account
        // whose password differs (changed in the app, or a new configured value) is set back on start; their old tokens stop working.
        var reset = cfg.GetValue("Seed:ResetPasswords", false);
        if (reset && !string.IsNullOrWhiteSpace(phone) && !string.IsNullOrWhiteSpace(pass))
        {
            var boot = await db.Users.FirstOrDefaultAsync(u => u.Role == Roles.Admin && u.LegacyCode == null && u.Phone == phone);
            if (boot != null && (!DemoSeed.Matches(pw, boot.PasswordHash, pass) || boot.LockedUntil != null || boot.MustChangePassword))
            {
                boot.PasswordHash = pw.Hash(pass); boot.CredentialVersion++; boot.FailedLogins = 0; boot.LockedUntil = null; boot.MustChangePassword = false;
                await db.SaveChangesAsync();
                log.LogInformation("Bootstrap administrator password reset from configuration ({Phone}).", phone);
            }
        }
        if (!cfg.GetValue("Seed:DemoData", false)) return;
        var demo = cfg["Seed:DemoPassword"];
        if (string.IsNullOrWhiteSpace(demo)) { log.LogWarning("Seed:DemoData is true but Seed:DemoPassword is empty; demo data skipped."); return; }
        // Demo administrators (ADM-1001) use Seed:DemoAdminPassword; when it is not set they share Seed:DemoPassword.
        var demoAdmin = string.IsNullOrWhiteSpace(cfg["Seed:DemoAdminPassword"]) ? demo : cfg["Seed:DemoAdminPassword"]!;
        var mode = Enum.TryParse<DemoSeedMode>(cfg["Seed:DemoDataMode"], true, out var m) ? m : DemoSeedMode.Sync;

        try
        {
            var summary = await DemoSeed.RunAsync(db, pw, demo, demoAdmin, mode, reset);
            log.LogInformation("Demo data synchronised ({Mode}: {Summary}).", mode, summary);
        }
        catch (DbUpdateException ex)
        {
            // One atomic save: on a conflict nothing is written and the API still starts.
            db.ChangeTracker.Clear();
            log.LogError(ex, "Demo data could not be synchronised; nothing was written. Use an empty database or Seed:DemoDataMode=InsertMissing. {Message}", ex.InnerException?.Message ?? ex.Message);
        }
    }
}
