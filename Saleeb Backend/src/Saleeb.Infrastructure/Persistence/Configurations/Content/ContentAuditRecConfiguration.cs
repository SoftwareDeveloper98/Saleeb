using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Content;

public sealed class ContentAuditRecConfiguration : IEntityTypeConfiguration<ContentAuditRec>
{
    public void Configure(EntityTypeBuilder<ContentAuditRec> e)
    {
        e.Property(x => x.Kind).HasMaxLength(30); e.Property(x => x.ContentId).HasMaxLength(64); e.Property(x => x.Action).HasMaxLength(60); e.Property(x => x.From).HasMaxLength(512); e.Property(x => x.To).HasMaxLength(512); e.Property(x => x.Detail).HasMaxLength(500); e.HasIndex(x => new { x.FamilyId, x.Kind, x.CreatedAt });
    }
}
