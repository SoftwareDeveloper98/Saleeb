namespace Saleeb.Domain;

public class AttendancePolicy : BaseEntity
{
    public Guid FamilyId { get; set; }
    public int LateAfterMinutes { get; set; } = 15;
    public int PointsForPresent { get; set; } = 10;
    public int PointsForLate { get; set; } = 5;
    public int QrValiditySeconds { get; set; } = 60;
    public bool AllowOtherClassStudents { get; set; }
}

public class AttendanceSession : BaseEntity
{
    public Guid FamilyId { get; set; }
    public Guid GroupId { get; set; }
    public string Title { get; set; } = "";
    public string? TitleEn { get; set; }
    public DateTime ScheduledAt { get; set; }
    public string Status { get; set; } = "open"; // open | closed
}

public class AttendanceRecord : BaseEntity
{
    public Guid SessionId { get; set; }
    public Guid StudentId { get; set; }
    public string Status { get; set; } = "present"; // present | late | absent | excused
    public string Method { get; set; } = "manual"; // manual | qr
    public Guid? RecordedBy { get; set; }
    public DateTime RecordedAt { get; set; } = DateTime.UtcNow;
}
