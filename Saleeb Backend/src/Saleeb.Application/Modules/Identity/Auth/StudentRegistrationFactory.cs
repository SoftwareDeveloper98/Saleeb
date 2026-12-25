using System.Globalization;
using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;
using Saleeb.Application.Modules.Identity.Contracts;

namespace Saleeb.Application.Modules.Identity.Auth;

/// <summary>Builds and persists the student account, consents, family membership, group placement and audit trail.</summary>
public sealed class StudentRegistrationFactory
{
    private readonly IIdentityDbContext _db;
    private readonly IdentitySupport _support;
    private readonly IPasswordService _pw;
    private readonly RecoveryOptions _recovery;

    public StudentRegistrationFactory(IIdentityDbContext db, IdentitySupport support, IPasswordService pw, RecoveryOptions recovery)
    {
        _db = db;
        _support = support;
        _pw = pw;
        _recovery = recovery;
    }

    public async Task<ApiResult> RegisterAsync(RegisterRequest r, CancellationToken ct)
    {
        DateTime? birthDate = null;
        var isMinor = false;
        if (!string.IsNullOrWhiteSpace(r.BirthDate))
        {
            DateOnly.TryParseExact(r.BirthDate.Trim(), "yyyy-MM-dd", CultureInfo.InvariantCulture, DateTimeStyles.None, out var parsedBirth);
            birthDate = parsedBirth.ToDateTime(TimeOnly.MinValue, DateTimeKind.Utc);
            var today = DateOnly.FromDateTime(DateTime.UtcNow);
            var age = today.Year - parsedBirth.Year - (today < parsedBirth.AddYears(today.Year - parsedBirth.Year) ? 1 : 0);
            isMinor = age < 18;
        }
        var acceptedVersion = string.IsNullOrWhiteSpace(r.AcceptedLegalVersion) ? null : r.AcceptedLegalVersion.Trim();
        var stage = await _db.Stages.Where(s => s.Id == r.GradeId && s.Status == "active").Select(s => new { s.Id, s.FamilyId }).FirstOrDefaultAsync(ct)
            ?? throw ApiException.Validation("gradeId", "Unknown or inactive stage.");
        if (!await _db.Families.AnyAsync(f => f.Id == stage.FamilyId && f.Enabled, ct))
            throw ApiException.Validation("gradeId", "This family is not accepting registrations.");
        var legacyDirect = r.GroupId is null && _recovery.AllowLegacyRegistration;
        var groupId = r.GroupId ?? Guid.Empty;
        if (legacyDirect)
        {
            // Legacy clients without a class selection are auto-placed in the stage's first class in
            // Development/Testing only. Production requests must name a class and always go through review.
            var firstGroup = await _db.Groups.Where(g => g.StageId == stage.Id && g.FamilyId == stage.FamilyId && g.Status == "active")
                .OrderBy(g => g.Order).Select(g => (Guid?)g.Id).FirstOrDefaultAsync(ct);
            groupId = firstGroup ?? Guid.Empty;
        }
        var nationalId = await _support.ResolveNationalIdAsync(r.NationalId, ct);
        var phone = r.Phone.Trim();
        var u = new User
        {
            Role = Roles.Student,
            FullName = r.FullName.Trim(),
            DisplayName = r.FullName.Trim(),
            Phone = phone,
            NationalId = nationalId,
            FatherPhone = string.IsNullOrWhiteSpace(r.FatherPhone) ? null : r.FatherPhone.Trim(),
            MotherPhone = string.IsNullOrWhiteSpace(r.MotherPhone) ? null : r.MotherPhone.Trim(),
            WhatsAppPhone = string.IsNullOrWhiteSpace(r.WhatsAppPhone) ? null : r.WhatsAppPhone.Trim(),
            ConfessionFather = r.ConfessionFather.Trim(),
            ConfessionChurch = r.ConfessionChurch.Trim(),
            IsDeacon = r.IsDeacon!.Value,
            OutsideArea = r.OutsideArea!.Value,
            RegistrationNotes = string.IsNullOrWhiteSpace(r.RegistrationNotes) ? null : r.RegistrationNotes.Trim(),
            EgyptianFootballTeamId = r.EgyptianFootballTeamId,
            InternationalFootballTeamId = r.InternationalFootballTeamId,
            BirthDate = birthDate,
            GuardianName = string.IsNullOrWhiteSpace(r.GuardianName) ? null : r.GuardianName.Trim(),
            GuardianPhone = string.IsNullOrWhiteSpace(r.GuardianPhone) ? null : r.GuardianPhone.Trim(),
            PasswordHash = _pw.Hash(r.Password),
            Status = legacyDirect ? "active" : "pending"
        };
        _db.Users.Add(u);
        if (acceptedVersion != null)
        {
            var consentAt = DateTime.UtcNow;
            foreach (var doc in LegalDocuments.All)
                _db.UserConsents.Add(new UserConsent
                {
                    UserId = u.Id,
                    DocumentKey = doc.Key,
                    Version = acceptedVersion,
                    AcceptedAt = consentAt,
                    Source = "registration",
                    GuardianName = isMinor ? u.GuardianName : null,
                    GuardianPhone = isMinor ? u.GuardianPhone : null,
                    CreatedBy = u.Id,
                });
        }
        _db.FamilyMembers.Add(new FamilyMember { FamilyId = stage.FamilyId, UserId = u.Id, RoleInFamily = Roles.Student });
        if (groupId != Guid.Empty)
            _db.GroupAssignments.Add(new GroupAssignment { GroupId = groupId, UserId = u.Id, AssignmentRole = "student", CreatedBy = null });
        if (!legacyDirect)
            _db.AuditLogs.Add(new AuditLog { ActorId = null, Action = "student.registration.submit", Entity = "User", EntityId = u.Id.ToString(), Detail = $"family:{stage.FamilyId};group:{groupId}" });
        await _db.SaveChangesAsync(ct);
        if (legacyDirect) return new ApiResult(201, await _support.IssueAsync(u, null, ct));
        return new ApiResult(202, new RegistrationSubmittedDto(u.Id, u.FullName, nationalId, u.Status));
    }
}
