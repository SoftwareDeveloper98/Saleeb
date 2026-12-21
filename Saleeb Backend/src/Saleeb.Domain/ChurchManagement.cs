namespace Saleeb.Domain;

// ---------------------------------------------------------------- church management (merged from Backend 2)
// Backend 2 scoped every registry row by an integer ChurchId. The merged backend serves one church per
// deployment, so the church key is dropped and every reference uses GUIDs to the existing Family/User tables.
// Assignment periods are inclusive of FromDate and exclusive of ToDate; ToDate == null means "still active".

/// <summary>A school level within the church (e.g. "Grade 6").</summary>
public class Grade : BaseEntity
{
    public string Name { get; set; } = "";
}

/// <summary>A class belongs to one family and one grade. Students enroll over time and servants serve over time.</summary>
public class ChurchClass : BaseEntity
{
    public Guid FamilyId { get; set; }
    public Guid GradeId { get; set; }
    public string Name { get; set; } = "";
    public string? Description { get; set; }
    public bool Disabled { get; set; }
}

/// <summary>A servant's service period in a class.</summary>
public class ClassServant : BaseEntity
{
    public Guid ClassId { get; set; }
    public Guid ServantId { get; set; }
    public DateOnly FromDate { get; set; }
    public DateOnly? ToDate { get; set; }
}

/// <summary>A student's enrollment period in a class.</summary>
public class StudentClassEnrollment : BaseEntity
{
    public Guid ClassId { get; set; }
    public Guid StudentId { get; set; }
    public DateOnly FromDate { get; set; }
    public DateOnly? ToDate { get; set; }
}

/// <summary>Reusable parent/guardian contact record; siblings can share one.</summary>
public class Guardian : BaseEntity
{
    public string FullName { get; set; } = "";
    public string PhoneNumber { get; set; } = "";
}

/// <summary>One Father and one Mother link per student (see <see cref="StudentGuardian"/>).</summary>
public class StudentGuardian : BaseEntity
{
    public Guid StudentId { get; set; }
    public Guid GuardianId { get; set; }
    /// <summary>Father | Mother</summary>
    public string Relationship { get; set; } = "Father";
}

/// <summary>A church member (login account) who can be assigned as a responsible servant. Grants no permissions.</summary>
public class Servant : BaseEntity
{
    public Guid UserId { get; set; }
}

/// <summary>
/// A student registry record. A student can exist before having a login: <see cref="UserId"/> is optional
/// and points at the student's <see cref="User"/> account when one exists.
/// </summary>
public class Student : BaseEntity
{
    public string StudentCode { get; set; } = "";
    public string FullName { get; set; } = "";
    public string PhoneNumber { get; set; } = "";
    public Guid? UserId { get; set; }
}

/// <summary>Sensitive details, kept in a separate table so list queries never load them. Requires explicit permission.</summary>
public class StudentPrivateInformation : BaseEntity
{
    public Guid StudentId { get; set; }
    public string? Address { get; set; }
    public DateOnly? BirthDate { get; set; }
    public string? ConfessionFatherName { get; set; }
}

/// <summary>A student's family assignment over time. Non-overlapping; at most one open row per student.</summary>
public class StudentFamilyAssignment : BaseEntity
{
    public Guid StudentId { get; set; }
    public Guid FamilyId { get; set; }
    public DateOnly FromDate { get; set; }
    public DateOnly? ToDate { get; set; }
}

/// <summary>A student's link to a responsible servant over time. Non-overlapping per student/servant pair.</summary>
public class StudentServantAssignment : BaseEntity
{
    public Guid StudentId { get; set; }
    public Guid ServantId { get; set; }
    public DateOnly FromDate { get; set; }
    public DateOnly? ToDate { get; set; }
}
