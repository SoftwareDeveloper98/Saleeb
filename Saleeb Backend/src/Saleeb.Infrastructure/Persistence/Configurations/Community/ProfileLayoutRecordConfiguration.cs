using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Community;

public sealed class ProfileLayoutRecordConfiguration : IEntityTypeConfiguration<ProfileLayoutRecord>
{
    public void Configure(EntityTypeBuilder<ProfileLayoutRecord> e)
    {
        e.Property(x => x.Status).HasMaxLength(16); e.HasOne<Family>().WithMany().HasForeignKey(x => x.FamilyId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.FamilyId, x.Status }).IsUnique().HasFilter("[IsDeleted] = 0");
    }
}
