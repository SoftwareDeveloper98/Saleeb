using System.Globalization;
using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Identity.Contracts;

namespace Saleeb.Application.Modules.Identity.Auth;

/// <summary>Validates a student registration in the same order and with the same field errors as the legacy service.</summary>
public sealed class RegisterStudentValidator : IRequestValidator<RegisterStudentCommand>
{
    private readonly IIdentityDbContext _db;
    private readonly IPasswordService _pw;
    private readonly LegalOptions _legal;
    private readonly RecoveryOptions _recovery;

    public RegisterStudentValidator(IIdentityDbContext db, IPasswordService pw, LegalOptions legal, RecoveryOptions recovery)
    {
        _db = db;
        _pw = pw;
        _legal = legal;
        _recovery = recovery;
    }

    private static IReadOnlyList<RequestValidationError> Fail(string field, string message) => [new(field, message)];

    public async Task<IReadOnlyList<RequestValidationError>> ValidateAsync(RegisterStudentCommand command, CancellationToken ct)
    {
        var r = command.Request;
        if (string.IsNullOrWhiteSpace(r.FatherPhone) && string.IsNullOrWhiteSpace(r.MotherPhone))
            return Fail("parentContact", "Please provide at least one parent/guardian mobile number.");
        if (r.FullName.Trim().Split((char[]?)null, StringSplitOptions.RemoveEmptyEntries).Length != 4)
            return Fail("fullName", "Enter the student's full four-part name.");
        _pw.Validate(r.Password);
        // Legal/age gate: production requires current-version Terms + Privacy acceptance and guardian consent for minors.
        var acceptedVersion = string.IsNullOrWhiteSpace(r.AcceptedLegalVersion) ? null : r.AcceptedLegalVersion.Trim();
        if (acceptedVersion != null && !string.Equals(acceptedVersion, _legal.Version, StringComparison.Ordinal))
            return Fail("acceptedLegalVersion", "The Terms of Use or Privacy Policy changed. Review and accept the current version.");
        if (_legal.RequireConsent && acceptedVersion == null)
            return Fail("acceptedLegalVersion", "You must accept the Terms of Use and Privacy Policy to register.");
        if (!string.IsNullOrWhiteSpace(r.BirthDate))
        {
            if (!DateOnly.TryParseExact(r.BirthDate.Trim(), "yyyy-MM-dd", CultureInfo.InvariantCulture, DateTimeStyles.None, out var parsedBirth) ||
                parsedBirth > DateOnly.FromDateTime(DateTime.UtcNow) || parsedBirth.Year < 1900)
                return Fail("birthDate", "Enter a valid birth date.");
            var today = DateOnly.FromDateTime(DateTime.UtcNow);
            var age = today.Year - parsedBirth.Year - (today < parsedBirth.AddYears(today.Year - parsedBirth.Year) ? 1 : 0);
            var isMinor = age < 18;
            if (isMinor && _legal.RequireConsent)
            {
                if (string.IsNullOrWhiteSpace(r.GuardianName) || r.GuardianName.Trim().Length < 2)
                    return Fail("guardianName", "A parent or guardian name is required for minors.");
                if (string.IsNullOrWhiteSpace(r.GuardianPhone))
                    return Fail("guardianPhone", "A parent or guardian phone is required for minors.");
                if (r.GuardianConsent != true)
                    return Fail("guardianConsent", "Guardian consent is required for minors.");
            }
        }
        else if (_legal.RequireConsent)
        {
            return Fail("birthDate", "Enter the student's birth date.");
        }
        var stage = await _db.Stages.Where(s => s.Id == r.GradeId && s.Status == "active").Select(s => new { s.Id, s.FamilyId }).FirstOrDefaultAsync(ct);
        if (stage == null) return Fail("gradeId", "Unknown or inactive stage.");
        if (!await _db.Families.AnyAsync(f => f.Id == stage.FamilyId && f.Enabled, ct))
            return Fail("gradeId", "This family is not accepting registrations.");
        if (r.EgyptianFootballTeamId is not Guid egyptianTeamId || r.InternationalFootballTeamId is not Guid internationalTeamId)
            return Fail("footballTeamId", "Choose a team in both football lists.");
        if (!await _db.FootballTeams.AnyAsync(t => t.Id == egyptianTeamId && t.Category == "egyptian" && t.Kind == "club", ct))
            return Fail("egyptianFootballTeamId", "Choose a valid Egyptian football club.");
        if (!await _db.FootballTeams.AnyAsync(t => t.Id == internationalTeamId && t.Category == "international" && t.Kind == "club", ct))
            return Fail("internationalFootballTeamId", "Choose a valid international football club.");
        var phone = r.Phone.Trim();
        if (await _db.Users.AnyAsync(u => u.Phone == phone, ct))
            throw ApiException.Conflict("This phone number is already registered.", "duplicate_phone");
        if (r.IsDeacon is null) return Fail("isDeacon", "Choose whether the student is a deacon.");
        if (r.OutsideArea is null) return Fail("outsideArea", "Choose whether the student is outside the area.");
        var legacyDirect = r.GroupId is null && _recovery.AllowLegacyRegistration;
        if (r.GroupId is null && !legacyDirect)
            return Fail("groupId", "Choose a valid class in the selected academic year.");
        var groupId = r.GroupId ?? Guid.Empty;
        if (groupId != Guid.Empty && !await _db.Groups.AnyAsync(g => g.Id == groupId && g.StageId == stage.Id && g.FamilyId == stage.FamilyId && g.Status == "active", ct))
            return Fail("groupId", "Choose a valid class in the selected academic year.");
        await NationalIdRules.ResolveNewAsync(_db.Users, r.NationalId, ct);
        return Array.Empty<RequestValidationError>();
    }
}
