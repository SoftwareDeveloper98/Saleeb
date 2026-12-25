using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Saleeb.Domain;

namespace Saleeb.Infrastructure.Persistence.Configurations.Identity;

public sealed class UserConfiguration : IEntityTypeConfiguration<User>
{
    public void Configure(EntityTypeBuilder<User> e)
    {
        e.Property(x => x.Role).HasMaxLength(24).IsRequired();
        e.Property(x => x.FullName).HasMaxLength(200).IsRequired();
        e.Property(x => x.DisplayName).HasMaxLength(200);
        e.Property(x => x.Phone).HasMaxLength(32);
        e.Property(x => x.Email).HasMaxLength(256);
        e.Property(x => x.Username).HasMaxLength(64);
        e.Property(x => x.PasswordHash).HasMaxLength(512);
        e.Property(x => x.Status).HasMaxLength(16);
        e.Property(x => x.RegistrationRejectionReason).HasMaxLength(500);
        e.Property(x => x.Avatar).HasMaxLength(500);
        e.Property(x => x.PendingAvatar).HasMaxLength(500);
        e.Property(x => x.NationalId).HasMaxLength(32);
        e.Property(x => x.WhatsAppPhone).HasMaxLength(32);
        e.Property(x => x.RegistrationNotes).HasMaxLength(500);
        e.Property(x => x.OutsideArea).HasDefaultValue(false);
        e.Property(x => x.ServiceClass).HasMaxLength(160);
        e.Property(x => x.ServiceClassYear).HasMaxLength(80);
        e.Property(x => x.AddressBuilding).HasMaxLength(80);
        e.Property(x => x.AddressStreet).HasMaxLength(160);
        e.Property(x => x.AddressBranchesFrom).HasMaxLength(250);
        e.Property(x => x.AddressLandmark).HasMaxLength(250);
        e.Property(x => x.AddressFloor).HasMaxLength(40);
        e.Property(x => x.AddressApartment).HasMaxLength(40);
        e.Property(x => x.LegacyCode).HasMaxLength(40);
        e.HasIndex(x => x.Phone).IsUnique().HasFilter("[Phone] IS NOT NULL AND [IsDeleted] = 0");
        e.HasIndex(x => x.Email).IsUnique().HasFilter("[Email] IS NOT NULL AND [IsDeleted] = 0");
        e.HasIndex(x => x.Username).IsUnique().HasFilter("[Username] IS NOT NULL AND [IsDeleted] = 0");
        e.HasIndex(x => x.NationalId).IsUnique().HasFilter("[NationalId] IS NOT NULL AND [IsDeleted] = 0");
        e.HasIndex(x => new { x.Role, x.Status });
        e.HasIndex(x => x.LegacyCode);
        e.ToTable(t => t.HasCheckConstraint("CK_Users_Role", "[Role] IN ('admin','secretary','assistant_secretary','servant','student')"));

        e.HasOne<FootballTeam>().WithMany().HasForeignKey(x => x.EgyptianFootballTeamId).OnDelete(DeleteBehavior.Restrict);
        e.HasOne<FootballTeam>().WithMany().HasForeignKey(x => x.InternationalFootballTeamId).OnDelete(DeleteBehavior.Restrict);

        e.Property(x => x.Bio).HasMaxLength(500); e.Property(x => x.BioEn).HasMaxLength(500); e.Property(x => x.ConfessionFather).HasMaxLength(200); e.Property(x => x.ConfessionFatherEn).HasMaxLength(200); e.Property(x => x.ConfessionChurch).HasMaxLength(200); e.Property(x => x.ConfessionChurchEn).HasMaxLength(200); e.Property(x => x.TalentsJson).HasMaxLength(2000);
    }
}
