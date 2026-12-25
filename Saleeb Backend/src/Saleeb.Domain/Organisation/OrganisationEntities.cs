namespace Saleeb.Domain;

public class FootballTeam : BaseEntity
{
    /// <summary>egyptian or international.</summary>
    public string Category { get; set; } = "international";
    /// <summary>club or legacy national_team record.</summary>
    public string Kind { get; set; } = "club";
    public string Name { get; set; } = "";
    public string Country { get; set; } = "";
    /// <summary>API-Football team id, learned from fixture feeds; nullable for teams not seen yet.</summary>
    public int? ApiFootballTeamId { get; set; }
}

public class Church : BaseEntity { public string Name { get; set; } = ""; public string? NameEn { get; set; } public string? Code { get; set; } }

public class Family : BaseEntity
{
    public Guid? ChurchId { get; set; }
    public string Name { get; set; } = "";
    public string? NameEn { get; set; }
    public string? Tagline { get; set; }
    public string? TaglineEn { get; set; }
    public string? Description { get; set; }
    public string? DescriptionEn { get; set; }
    public string? Logo { get; set; }
    public bool Enabled { get; set; } = true;
}

public class FamilyMember : BaseEntity
{
    public Guid FamilyId { get; set; }
    public Guid UserId { get; set; }
    public string RoleInFamily { get; set; } = Roles.Student;
}

public class Stage : BaseEntity { public Guid FamilyId { get; set; } public string Name { get; set; } = ""; public string? NameEn { get; set; } public int Order { get; set; } public string Status { get; set; } = "active"; /* active | inactive | archived */ }

public class Group : BaseEntity { public Guid StageId { get; set; } public Guid FamilyId { get; set; } public string Name { get; set; } = ""; public string? NameEn { get; set; } public int Order { get; set; } public string Status { get; set; } = "active"; /* active | inactive | archived */ }

/// <summary>Assistant Amin responsibility over one academic year (Stage); multiple assistants per stage are allowed.</summary>
public class StageAssignment : BaseEntity
{
    public Guid StageId { get; set; }
    public Guid UserId { get; set; }
    public DateTime From { get; set; } = DateTime.UtcNow;
    public DateTime? To { get; set; }
}

public class GroupAssignment : BaseEntity
{
    public Guid GroupId { get; set; }
    public Guid UserId { get; set; }
    public string AssignmentRole { get; set; } = "student"; // student | servant | assistant_secretary
    // Kept for existing SQL schemas. Class membership never promotes a user to leader.
    public bool IsLeader { get; private set; }
    /// <summary>For a student row: the servant of the same group who looks after them.</summary>
    public Guid? ServantId { get; set; }
    public DateTime From { get; set; } = DateTime.UtcNow;
    public DateTime? To { get; set; }
}
