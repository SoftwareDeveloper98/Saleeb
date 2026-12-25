using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Organisation;

public sealed class FootballTeamConfiguration : IEntityTypeConfiguration<FootballTeam>
{
    public void Configure(EntityTypeBuilder<FootballTeam> e)
    {
        e.Property(x => x.Category).HasMaxLength(24).IsRequired();
        e.Property(x => x.Kind).HasMaxLength(24).IsRequired();
        e.Property(x => x.Name).HasMaxLength(200).IsRequired();
        e.Property(x => x.Country).HasMaxLength(120).IsRequired();
        e.HasIndex(x => x.ApiFootballTeamId).IsUnique().HasFilter("[ApiFootballTeamId] IS NOT NULL");
        e.HasIndex(x => new { x.Category, x.Name });
        e.HasIndex(x => new { x.Category, x.Country, x.Name });
    }
}
