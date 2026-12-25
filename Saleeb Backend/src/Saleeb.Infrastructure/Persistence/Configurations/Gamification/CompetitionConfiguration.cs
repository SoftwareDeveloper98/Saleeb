using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Gamification;

public sealed class CompetitionConfiguration : IEntityTypeConfiguration<Competition>
{
    public void Configure(EntityTypeBuilder<Competition> e)
    {
        e.Property(x => x.Title).HasMaxLength(200); e.Property(x => x.Scope).HasMaxLength(16); e.Property(x => x.Status).HasMaxLength(16);
        e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict);
        e.HasOne<Group>().WithMany().HasForeignKey(x => x.GroupId).OnDelete(DeleteBehavior.Restrict);
        e.HasIndex(x => new { x.FamilyId, x.Status });
        e.ToTable(t => t.HasCheckConstraint("CK_Competitions_Scope", "[Scope] IN ('family','group')"));
    }
}
