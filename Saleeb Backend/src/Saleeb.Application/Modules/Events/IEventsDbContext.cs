using Microsoft.EntityFrameworkCore;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.Events;

/// <summary>Narrow persistence surface for the Events module, implemented by the shared AppDbContext.</summary>
public interface IEventsDbContext
{
    DbSet<ContentAuditRec> ContentAudits { get; }
    DbSet<EventRegistration> EventRegistrations { get; }
    DbSet<FamilyEvent> Events { get; }
    DbSet<FamilyMember> FamilyMembers { get; }
    DbSet<User> Users { get; }
    Task<int> SaveChangesAsync(CancellationToken cancellationToken = default);
}
