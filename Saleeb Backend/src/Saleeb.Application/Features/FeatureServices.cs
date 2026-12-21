using Microsoft.Extensions.DependencyInjection;
using Saleeb.Application.Features.ChurchManagement;
using Saleeb.Application.Features.Scripture;

namespace Saleeb.Application.Features;

public static class FeatureServices
{
    public static IServiceCollection AddFeatureServices(this IServiceCollection s)
    {
        s.AddScoped<IStudentsService, StudentsService>();
        s.AddScoped<IAccountsService, AccountsService>();
        s.AddScoped<IAttendanceService, AttendanceService>();
        s.AddScoped<IAuthService, AuthService>();
        s.AddScoped<ICommunityService, CommunityService>();
        s.AddScoped<IEventsService, EventsService>();
        s.AddScoped<INotificationsService, NotificationsService>();
        s.AddScoped<IHomeService, HomeService>();
        s.AddScoped<ISocialProfileService, SocialProfileService>();
        s.AddScoped<IAboutService, AboutService>();
        s.AddScoped<IChatService, ChatService>();
        s.AddScoped<IWheelService, WheelService>();
        s.AddScoped<ContentAccess>();
        s.AddScoped<ContentStore>();
        s.AddScoped<IDailyVerseService, DailyVerseService>();
        s.AddScoped<ITourService, TourService>();
        s.AddScoped<IHotCampaignService, HotCampaignService>();
        s.AddScoped<IPasswordResetService, PasswordResetService>();
        s.AddScoped<HotNotificationDispatcher>();
        s.AddScoped<IDashboardService, DashboardService>();
        s.AddScoped<PermissionWorkspaceStore>();
        s.AddScoped<IPermissionsService, PermissionsService>();
        s.AddScoped<IMediaService, MediaService>();
        s.AddScoped<IShopCatalogService, ShopCatalogService>();
        s.AddScoped<IShopWalletService, ShopWalletService>();
        s.AddScoped<IShopExtrasService, ShopExtrasService>();
        s.AddScoped<IInteractionService, InteractionService>();
        s.AddScoped<IModerationService, ModerationService>();
        s.AddScoped<IShopOrdersService, ShopOrdersService>();
        s.AddScoped<IGamificationCatalogService, GamificationCatalogService>();
        s.AddScoped<IGamificationCompetitionsService, GamificationCompetitionsService>();
        s.AddScoped<IGamificationExtrasService, GamificationExtrasService>();
        s.AddScoped<IOnboardingService, OnboardingService>();
        s.AddScoped<ISeasonsService, SeasonsService>();
        s.AddScoped<IGamificationChallengesService, GamificationChallengesService>();
        s.AddScoped<IGamificationSubmissionsService, GamificationSubmissionsService>();
        s.AddScoped<IGamificationPointsService, GamificationPointsService>();
        s.AddScoped<ILegacyEngagementService, LegacyEngagementService>();
        s.AddScoped<IOrgFamiliesService, OrgFamiliesService>();
        s.AddScoped<IOrgStructureService, OrgStructureService>();
        s.AddScoped<IOrgMembershipService, OrgMembershipService>();
        s.AddScoped<IOrgAdminService, OrgAdminService>();
        // merged from Backend 2
        s.AddScoped<IBibleService, BibleService>();
        s.AddSingleton<IAgpeyaService, AgpeyaService>();
        s.AddScoped<IChurchClassService, ChurchClassService>();
        s.AddScoped<IStudentRegistryService, StudentRegistryService>();
        return s;
    }
}
