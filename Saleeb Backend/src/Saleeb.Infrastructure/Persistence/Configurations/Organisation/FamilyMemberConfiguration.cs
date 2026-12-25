using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Organisation;

public sealed class FamilyMemberConfiguration : IEntityTypeConfiguration<FamilyMember>
{
    public void Configure(EntityTypeBuilder<FamilyMember> e)
    {
        e.Property(x => x.RoleInFamily).HasMaxLength(24);
        e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict);
        e.HasOne<User>().WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict);
        e.HasIndex(x => new { x.FamilyId, x.UserId });
        e.HasIndex(x => x.UserId);
        e.HasIndex(x => new { x.FamilyId, x.RoleInFamily });
        // Single-secretary-per-family is enforced by the application operations (AccountsOperations, OrgFamiliesOperations,
        // OrgAdminOperations); a database filter would also reject historical/assistant secretary rows and test fixtures.
    }
}
