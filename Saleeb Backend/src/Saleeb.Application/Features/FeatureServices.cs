using Microsoft.Extensions.DependencyInjection;
using Saleeb.Application.Features.ChurchManagement;
using Saleeb.Application.Features.Scripture;

namespace Saleeb.Application.Features;

public static class FeatureServices
{
    public static IServiceCollection AddFeatureServices(this IServiceCollection s)
    {
        s.AddScoped<StudentsOperations>();
        s.AddScoped<AccountsOperations>();
        s.AddScoped<CommunityOperations>();
        s.AddScoped<EventsOperations>();
        s.AddScoped<NotificationsOperations>();
        s.AddScoped<HomeOperations>();
        s.AddScoped<SocialProfileOperations>();
        s.AddScoped<AboutOperations>();
        s.AddScoped<ChatOperations>();
        s.AddScoped<ContentAccess>();
        s.AddScoped<ContentStore>();
        s.AddScoped<DailyVerseOperations>();
        s.AddScoped<TourOperations>();
        s.AddScoped<HotCampaignOperations>();
        s.AddScoped<PasswordResetOperations>();
        s.AddScoped<HotNotificationDispatcher>();
        s.AddScoped<DashboardOperations>();
        s.AddScoped<MediaOperations>();
        s.AddScoped<InteractionOperations>();
        s.AddScoped<ModerationOperations>();
        s.AddScoped<GamificationCatalogOperations>();
        s.AddScoped<GamificationCompetitionsOperations>();
        s.AddScoped<GamificationExtrasOperations>();
        s.AddScoped<OnboardingOperations>();
        s.AddScoped<SeasonsOperations>();
        s.AddScoped<GamificationChallengesOperations>();
        s.AddScoped<GamificationSubmissionsOperations>();
        s.AddScoped<LegacyEngagementOperations>();
        s.AddScoped<OrgFamiliesOperations>();
        s.AddScoped<OrgStructureOperations>();
        s.AddScoped<OrgMembershipOperations>();
        s.AddScoped<OrgAdminOperations>();
        // merged from Backend 2
        s.AddScoped<BibleOperations>();
        s.AddSingleton<AgpeyaService>();
        s.AddScoped<ChurchClassOperations>();
        s.AddScoped<StudentRegistryOperations>();
        return s;
    }
}
