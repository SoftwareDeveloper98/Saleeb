using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Community;

public sealed class StudentPublishGrantConfiguration : IEntityTypeConfiguration<StudentPublishGrant>
{
    public void Configure(EntityTypeBuilder<StudentPublishGrant> e)
    {
        e.Property(x => x.Kind).HasMaxLength(16); e.HasOne<User>().WithMany().HasForeignKey(x => x.StudentId).OnDelete(DeleteBehavior.Restrict); e.HasIndex(x => new { x.FamilyId, x.StudentId, x.Kind });
    }
}
