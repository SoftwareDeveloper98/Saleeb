using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Shop;

public sealed class CurrencyTransactionConfiguration : IEntityTypeConfiguration<CurrencyTransaction>
{
    public void Configure(EntityTypeBuilder<CurrencyTransaction> e)
    {
        e.Property(x => x.Type).HasMaxLength(16); e.Property(x => x.NoteEn).HasMaxLength(500);
        e.HasOne<User>().WithMany().HasForeignKey(x => x.StudentId).OnDelete(DeleteBehavior.Restrict);
        e.HasIndex(x => new { x.FamilyId, x.StudentId, x.CreatedAt });
        e.HasIndex(x => x.RefId).IsUnique().HasFilter("[Type] = 'refund' AND [IsDeleted] = 0 AND [RefId] IS NOT NULL");
    }
}
