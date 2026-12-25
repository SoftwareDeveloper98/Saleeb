using Microsoft.EntityFrameworkCore;
using Saleeb.Domain;

namespace Saleeb.Application.Modules.SocialProfile;

/// <summary>Narrow persistence surface for the SocialProfile module, implemented by the shared AppDbContext.</summary>
public interface ISocialProfileDbContext
{
    DbSet<Family> Families { get; }
    DbSet<FamilyMember> FamilyMembers { get; }
    DbSet<Friendship> Friendships { get; }
    DbSet<GroupAssignment> GroupAssignments { get; }
    DbSet<Group> Groups { get; }
    DbSet<Post> Posts { get; }
    DbSet<ProfileLayoutRecord> ProfileLayouts { get; }
    DbSet<Stage> Stages { get; }
    DbSet<User> Users { get; }
    Task<int> SaveChangesAsync(CancellationToken cancellationToken = default);
}
