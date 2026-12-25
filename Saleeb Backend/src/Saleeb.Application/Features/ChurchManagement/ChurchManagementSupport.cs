using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;
using Saleeb.Domain;
using Saleeb.Application.Modules.ChurchManagement;

namespace Saleeb.Application.Features.ChurchManagement;

/// <summary>Permission keys of the merged Church Management module.</summary>
public static class ChurchManagementPermissions
{
    public const string View = "church_management.view";
    public const string Manage = "church_management.manage";
    public const string ViewPrivate = "church_management.view_private";
}

/// <summary>Shared rules and persistence helpers for the Church Management services.</summary>
public abstract class ChurchManagementOperations
{
    protected readonly IChurchManagementDbContext _db;
    protected readonly IAccessService _a;

    protected ChurchManagementOperations(IChurchManagementDbContext db, IAccessService a) { _db = db; _a = a; }

    /// <summary>Text that must be present and, once trimmed, fit the column limit.</summary>
    protected static string Required(string? value, int max, string field, string message)
    {
        if (string.IsNullOrWhiteSpace(value) || value.Trim().Length > max) throw ApiException.Validation(field, message);
        return value.Trim();
    }

    protected static bool ValidText(string? value, int max) => !string.IsNullOrWhiteSpace(value) && value.Trim().Length <= max;

    /// <summary>Inclusive start, exclusive end: the end must be after the start when present.</summary>
    protected static bool DatesValid(DateOnly from, DateOnly? to) => from != default && (to is null || to > from);

    protected static void EnsureAssignmentInput(AssignmentInput? input)
    {
        if (input is null || !DatesValid(input.FromDate, input.ToDate))
            throw ApiException.Validation("fromDate", "Use a start date and an optional later end date.");
    }

    /// <summary>Half-open interval overlap [from, to).</summary>
    protected static bool Overlaps(DateOnly from, DateOnly? to, DateOnly otherFrom, DateOnly? otherTo) =>
        (otherTo is null || from < otherTo) && (to is null || to > otherFrom);

    /// <summary>Only an open assignment can be ended, and its end date must be after its start date.</summary>
    protected static void EnsureCanEnd(DateOnly fromDate, DateOnly? currentToDate, EndAssignmentInput? input)
    {
        if (input is null || currentToDate is not null || input.ToDate <= fromDate)
            throw ApiException.Validation("toDate", "An open assignment must end after its start date.");
    }

    protected async Task SaveAsync(CancellationToken ct)
    {
        try
        {
            await _db.SaveChangesAsync(ct);
        }
        catch (DbUpdateException)
        {
            throw ApiException.Conflict("The operation conflicts with existing records.");
        }
    }

    protected void Audit(string action, Guid id, string? detail = null) =>
        _db.AuditLogs.Add(new AuditLog { ActorId = _a.UserId, Action = "church_management." + action, Entity = "church_management", EntityId = id.ToString(), Detail = detail });
}
