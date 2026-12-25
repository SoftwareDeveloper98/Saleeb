namespace Saleeb.Domain;

/// <summary>The five account roles Saleeb recognises. Stored as strings (see the Role CHECK constraint) to match the Flutter contract.</summary>
public static class Roles
{
    public const string Admin = "admin";
    public const string Secretary = "secretary";
    public const string AssistantSecretary = "assistant_secretary";
    public const string Servant = "servant";
    public const string Student = "student";
    public static readonly string[] All = [Admin, Secretary, AssistantSecretary, Servant, Student];
    public static bool IsStaff(string r) => r is Secretary or AssistantSecretary or Servant;
    /// <summary>Hierarchy rank: higher can manage lower.</summary>
    public static int Rank(string r) => r switch { Admin => 5, Secretary => 4, AssistantSecretary => 3, Servant => 2, _ => 1 };
}

/// <summary>
/// Base class for every persisted Saleeb entity: GUID v7 primary key, audit columns and soft delete.
/// <see cref="AppDbContext"/> applies the <c>!IsDeleted</c> global query filter to every subclass and
/// stamps <see cref="UpdatedAt"/> on modification; filtered unique indexes (<c>[IsDeleted] = 0</c>) keep
/// natural keys reusable after a soft delete.
/// </summary>
public abstract class BaseEntity
{
    /// <summary>Time-ordered GUID (v7): new rows append to the end of the clustered index instead of splitting random pages.</summary>
    public Guid Id { get; set; } = Guid.CreateVersion7();
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public Guid? CreatedBy { get; set; }
    public DateTime? UpdatedAt { get; set; }
    public Guid? UpdatedBy { get; set; }
    public bool IsDeleted { get; set; }
}
