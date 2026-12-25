import 'dart:async';

import 'package:saleeb_app/core/permissions/remote_permission_directory.dart';
import 'package:saleeb_app/features/chat/data/remote_chat_repository.dart';
import 'package:saleeb_app/features/community/data/remote_interaction_repository.dart';
import 'package:saleeb_app/features/competition/data/remote_competition_repository.dart';
import 'package:saleeb_app/features/families/data/remote_family_repository.dart';
import 'package:saleeb_app/features/family_content/data/remote_daily_verse_repository.dart';
import 'package:saleeb_app/features/hot_campaigns/data/remote_hot_campaign_repository.dart';
import 'package:saleeb_app/features/internal_onboarding/data/remote_tour_repository.dart';
import 'package:saleeb_app/features/lucky_wheel/data/remote_wheel_repository.dart';
import 'package:saleeb_app/features/onboarding/data/asset_onboarding_repository.dart';
import 'package:saleeb_app/features/rewards/data/remote_rewards_repository.dart';
import 'package:saleeb_app/features/settings/data/remote_about_info_repository.dart';
import 'package:saleeb_app/features/staff/data/remote_staff_repository.dart';
import 'package:saleeb_app/core/config/app_flavor.dart';
import 'package:saleeb_app/core/logging/logger_service.dart';
import 'package:saleeb_app/core/network/api_refresh_handler.dart';
import 'package:saleeb_app/features/shop/data/remote_shop_repository.dart';
import 'package:saleeb_app/features/community/data/remote_feed_repository.dart';
import 'package:saleeb_app/features/engagement/data/remote_events_repository.dart';
import 'package:saleeb_app/features/home/data/remote_home_repository.dart';
import 'package:saleeb_app/features/dashboard/data/remote_dashboard_repository.dart';
import 'package:saleeb_app/features/accounts/data/remote_accounts_repository.dart';
import 'package:saleeb_app/features/org/data/remote_org_repository.dart';
import 'package:saleeb_app/core/permissions/remote_permission_repository.dart';
import 'package:saleeb_app/features/profile/data/remote_profile_repository.dart';
import 'package:saleeb_app/features/my_account/data/remote_my_account_repository.dart';
import 'package:saleeb_app/features/reels/data/remote_reels_repository.dart';
import 'package:saleeb_app/features/social/data/remote_social_repository.dart';
import 'package:saleeb_app/features/home_config/data/remote_home_config_repository.dart';
import 'package:saleeb_app/features/dashboard/data/remote_user_admin_repository.dart';
import 'package:saleeb_app/features/accounts/data/remote_reset_repository.dart';
import 'package:saleeb_app/features/user_qr/data/remote_user_qr_repository.dart';
import 'package:saleeb_app/features/user_qr/domain/repositories/user_qr_repository.dart';
import 'package:saleeb_app/features/user_qr/domain/usecases/get_user_qr.dart';

import 'package:saleeb_app/features/gamification/data/remote_gami_repository.dart';
import 'package:saleeb_app/features/attendance/data/remote_attendance_repository.dart';
import 'package:saleeb_app/features/notifications/data/remote_notifications_repository.dart';
import 'package:saleeb_app/core/network/secure_token_store.dart';
import 'package:saleeb_app/features/auth/data/repositories/remote_auth_repository.dart';
import 'package:saleeb_app/features/auth/data/repositories/remote_student_registration_repository.dart';
import 'package:saleeb_app/features/auth/domain/repositories/student_registration_repository.dart';
import 'package:saleeb_app/features/legal/data/remote_legal_repository.dart';
import 'package:saleeb_app/features/legal/domain/repositories/legal_repository.dart';
import 'package:saleeb_app/features/settings/data/remote_account_deletion_repository.dart';
import 'package:saleeb_app/features/settings/domain/account_deletion_repository.dart';
import 'package:saleeb_app/core/clipboard/clipboard_service.dart';
import 'package:saleeb_app/core/media/media_library.dart';
import 'package:saleeb_app/core/async/paged_async_cubit.dart';
import 'package:saleeb_app/core/performance/request_deduper.dart';
import 'package:saleeb_app/core/widgets/app_image.dart' show AppImage;
import 'package:saleeb_app/features/shop/presentation/shop_ui.dart' show FamilyCurrencyChip;
import 'package:saleeb_app/core/performance/scoped_cache.dart';
import 'package:saleeb_app/core/performance/session_scope.dart';
import 'package:saleeb_app/features/families/domain/family_context.dart';
import 'package:saleeb_app/features/accounts/domain/accounts_repository.dart';
import 'package:saleeb_app/features/accounts/domain/reset_repository.dart';
import 'package:saleeb_app/features/org/domain/org_repository.dart';
import 'package:saleeb_app/core/time/trusted_clock.dart';
import 'package:saleeb_app/features/hot_campaigns/domain/hot_campaign_repository.dart';
import 'package:saleeb_app/features/hot_campaigns/presentation/hot_campaign_scheduler.dart';
import 'package:saleeb_app/features/gamification/domain/gami_access.dart';
import 'package:saleeb_app/features/family_content/data/remote_content_policy_repository.dart';
import 'package:saleeb_app/features/family_content/domain/content_policy_repository.dart';
import 'package:saleeb_app/features/org/domain/org_tables.dart';
import 'package:saleeb_app/features/gamification/domain/gami_repository.dart';
import 'package:saleeb_app/features/settings/domain/about_info.dart';
import 'package:saleeb_app/features/my_account/domain/my_account_repository.dart';
import 'package:saleeb_app/features/community/domain/interaction_repository.dart';
import 'package:saleeb_app/features/shop/domain/family_shop_access.dart';
import 'package:saleeb_app/features/shop/domain/shop_repository.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/family_wheel_access.dart';
import 'package:saleeb_app/features/dashboard/domain/dashboard_domain.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_repository.dart';
import 'package:saleeb_app/features/seasons/data/remote_season_repository.dart';
import 'package:saleeb_app/features/seasons/domain/season_repository.dart';
import 'package:saleeb_app/features/seasons/presentation/season_cubit.dart';
import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:saleeb_app/core/auth/rbac_store.dart';
import 'package:saleeb_app/features/management/domain/management_domain.dart';
import 'package:saleeb_app/core/permissions/access_engine.dart';
import 'package:saleeb_app/core/permissions/authorization_service.dart';
import 'package:saleeb_app/core/permissions/delegation_manager.dart';
import 'package:saleeb_app/features/internal_onboarding/domain/tour_repository.dart';
import 'package:saleeb_app/core/permissions/management_navigation.dart';
import 'package:saleeb_app/core/permissions/permission_manager.dart';
import 'package:saleeb_app/core/permissions/permission_repository.dart';
import 'package:saleeb_app/features/onboarding/domain/onboarding_repository.dart';
import 'package:saleeb_app/features/family_content/domain/content_access.dart';
import 'package:saleeb_app/features/family_content/domain/daily_verse.dart';
import 'package:saleeb_app/features/home_config/domain/home_config_repository.dart';
import 'package:saleeb_app/features/home_config/presentation/home_config_cubit.dart';
import 'package:saleeb_app/features/families/domain/family_domain.dart';
import 'package:saleeb_app/core/dialogs/dialog_theme_manager.dart';
import 'package:saleeb_app/features/dashboard/domain/user_admin.dart';
import 'package:saleeb_app/core/config/app_config.dart';
import 'package:saleeb_app/core/assets/shipped_json.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/appearance_cubit.dart';
import 'package:saleeb_app/core/network/dio_client.dart';
import 'package:saleeb_app/core/push/push_service.dart';
import 'package:saleeb_app/core/push/firebase_push_service.dart';
import 'package:saleeb_app/core/network/token_store.dart';
import 'package:saleeb_app/core/storage/local_storage.dart';
import 'package:saleeb_app/features/attendance/domain/repositories/attendance_repository.dart';
import 'package:saleeb_app/features/attendance/domain/usecases/attendance_usecases.dart';
import 'package:saleeb_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:saleeb_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:saleeb_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:saleeb_app/features/agpeya/data/asset_agpeya_repository.dart';
import 'package:saleeb_app/features/agpeya/domain/agpeya_domain.dart';
import 'package:saleeb_app/features/bible/data/asset_bible_repository.dart';
import 'package:saleeb_app/features/bible/domain/bible_domain.dart';
import 'package:saleeb_app/features/chat/domain/chat_domain.dart';
import 'package:saleeb_app/features/community/domain/feed_domain.dart';
import 'package:saleeb_app/features/engagement/domain/engagement_domain.dart';
import 'package:saleeb_app/features/staff/domain/staff_domain.dart';
import 'package:saleeb_app/features/competition/domain/competition_domain.dart';
import 'package:saleeb_app/features/home/domain/repositories/home_repository.dart';
import 'package:saleeb_app/features/home/domain/usecases/get_student_home.dart';
import 'package:saleeb_app/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:saleeb_app/features/notifications/domain/usecases/notifications_usecases.dart';
import 'package:saleeb_app/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:saleeb_app/features/profile/domain/repositories/profile_repository.dart';
import 'package:saleeb_app/features/profile/domain/usecases/profile_usecases.dart';
import 'package:saleeb_app/features/reels/domain/reels_domain.dart';
import 'package:saleeb_app/features/social/domain/social_domain.dart';
import 'package:saleeb_app/features/rewards/domain/repositories/rewards_repository.dart';
import 'package:saleeb_app/features/rewards/domain/usecases/rewards_usecases.dart';
import 'package:saleeb_app/features/rewards/presentation/cubit/points_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The app-wide service locator.
final GetIt sl = GetIt.instance;

/// Registers everything. Cubits that need an id are created by the routes
/// (see app_router.dart) from the use cases registered here.
Future<void> configureDependencies({
  LocalStorage? storage,
  LoggerService? logger,
}) async {
  final log = logger ?? LoggerServiceImpl();
  await log.init();
  // ---- core
  sl
    ..registerSingleton<LoggerService>(log)
    ..registerSingleton<LocalStorage>(
      storage ?? LocalStorage(await SharedPreferences.getInstance()),
    )
    ..registerSingleton<TokenStore>(
      await SecureTokenStore().load(),
    )
    ..registerLazySingleton<PushService>(
      () => FirebasePushService(sl<Dio>(), sl<LoggerService>()),
    )
    ..registerLazySingleton<LocaleCubit>(() => LocaleCubit(sl()))
    ..registerLazySingleton<AppearanceCubit>(() => AppearanceCubit(sl()))
    ..registerLazySingleton<DashboardRepository>(() => RemoteDashboardRepository(sl<Dio>()))
    ..registerLazySingleton<DialogThemeManager>(() => DialogThemeManager(sl<LocalStorage>()))
    ..registerLazySingleton<FamilyRepository>(() => RemoteFamilyRepository(sl<Dio>()))
    ..registerLazySingleton<OrgRepository>(() => RemoteOrgRepository(sl<Dio>()))
    ..registerLazySingleton<FamilyContentAccess>(() => FamilyContentAccess(sl<AuthorizationService>()))
    ..registerLazySingleton<DailyVerseRepository>(
      () => RemoteDailyVerseRepository(sl<Dio>()),
    )
    ..registerLazySingleton<HomeConfigRepository>(
      () => RemoteHomeConfigRepository(sl<Dio>()),
    )
    ..registerLazySingleton<HomeConfigCubit>(() => HomeConfigCubit(sl<HomeConfigRepository>()))
    ..registerLazySingleton<InternalOnboardingRepository>(
      () => RemoteTourRepository(sl<Dio>()),
    )
    ..registerLazySingleton<OnboardingRepository>(() => AssetOnboardingRepository(sl<ShippedJson>(), sl<Dio>()))
    ..registerSingleton<AuthorizationService>(AuthorizationService())
    ..registerLazySingleton<RemotePermissionRepository>(() => RemotePermissionRepository(sl<Dio>()))
    ..registerLazySingleton<PermissionRepository>(() => sl<RemotePermissionRepository>())
    ..registerLazySingleton<PermissionDirectory>(
      () => RemotePermissionDirectory(() => sl<AuthBloc>().state.user),
    )
    ..registerLazySingleton<AccessEngine>(() => AccessEngine(sl<AuthorizationService>(), sl<PermissionDirectory>()))
    ..registerLazySingleton<DelegationManager>(() => DelegationManager(sl<PermissionRepository>(), sl<AuthorizationService>(), sl<AccessEngine>()))
    ..registerLazySingleton<PermissionManager>(() => PermissionManager(sl<PermissionRepository>(), sl<AuthorizationService>()))
    ..registerLazySingleton<ManagementNavigationBuilder>(() => ManagementNavigationBuilder(sl<AuthorizationService>()))
    ..registerLazySingleton<RbacStore>(() => RbacStore(sl<LocalStorage>(), remote: sl<RemotePermissionRepository>(), authz: sl<AuthorizationService>()))
    ..registerLazySingleton<UserAdminRepository>(() => RemoteUserAdminRepository(sl<Dio>()))
    ..registerLazySingleton<TrustedClock>(() => TrustedClock())
    ..registerLazySingleton<FamilyWheelAccess>(() => FamilyWheelAccess(sl<AuthorizationService>()))
    ..registerLazySingleton<FamilyShopAccess>(() => FamilyShopAccess(sl<AuthorizationService>()))
    ..registerLazySingleton<ContentPolicyRepository>(() => RemoteContentPolicyRepository(sl<Dio>()))
    ..registerLazySingleton<GamiAccess>(() => GamiAccess(sl<AuthorizationService>(), OrgTables.new))
    ..registerLazySingleton<GamiRepository>(
      () => RemoteGamiRepository(sl<Dio>(), now: () => sl<TrustedClock>().now()),
    )
    ..registerLazySingleton<ShopRepository>(
      () => RemoteShopRepository(sl<Dio>(), now: () => sl<TrustedClock>().now()),
    )
    ..registerLazySingleton<WheelRepository>(() => RemoteWheelRepository(sl<Dio>()))
    ..registerLazySingleton<HotCampaignRepository>(() => RemoteHotCampaignRepository(sl<Dio>()))
    ..registerLazySingleton<HotCampaignScheduler>(() => HotCampaignScheduler(sl<HotCampaignRepository>()))
    ..registerLazySingleton<SeasonRepository>(() => RemoteSeasonRepository(sl<Dio>()))
    ..registerLazySingleton<SeasonCubit>(() => SeasonCubit(sl(), sl<LocalStorage>()))
    ..registerLazySingleton<Dio>(
      () => DioClient.create(
        tokenStore: sl(),
        refreshHandler: ApiRefreshHandler(sl<TokenStore>(), onSessionExpired: () async => sl<AuthBloc>().add(const AuthLogoutRequested())),
        logger: sl<LoggerService>(),
      ),
    )
    ..registerLazySingleton<ShippedJson>(() => const ShippedJson());
  sl<RbacStore>().restore();
  sl<AuthorizationService>().load(sl<PermissionRepository>().load());

  _registerRepositories();
  _registerUseCases();

  // ---- app-scoped state
  sl
    // ---- performance / session isolation (see core/performance/README.md)
    ..registerLazySingleton<SessionScope>(() {
      final s = SessionScope();
      s.register('FamilyContext', () => sl<FamilyContext>().clear());
      s.register('HomeConfig', () => sl<HomeConfigCubit>().clear());
      s.register('ShopCurrency', FamilyCurrencyChip.invalidate);
      s.register('ImageCache', AppImage.clearCaches);
      s.register('Push', () => sl<PushService>().stopSession());
      return s;
    })
    ..registerLazySingleton<MediaStorage>(() => LocalMediaStorage(sl<LocalStorage>()))
    ..registerLazySingleton<MediaLibrary>(() {
      final m = MediaLibrary(sl<LocalStorage>(), sl<AccessEngine>(), sl<MediaStorage>());
      AppImage.uploadedBytes = m.bytesOf;
      return m;
    })
    ..registerLazySingleton<ScopedCache>(() => ScopedCache(sl<SessionScope>()))
    ..registerLazySingleton<RequestDeduper>(() => RequestDeduper(sl<SessionScope>()))
    ..registerLazySingleton<IdempotencyKeys>(IdempotencyKeys.new)
    ..registerLazySingleton<AuthBloc>(
      () => AuthBloc(restoreSession: sl(), logOut: sl(), refreshUser: sl(), onSessionEnding: () => sl<SessionScope>().end()),
    )
    ..registerLazySingleton<NotificationsBloc>(
      () => NotificationsBloc(
        getNotifications: sl(),
        markRead: sl(),
        markAllRead: sl(),
      ),
    )
    ..registerLazySingleton<PointsCubit>(() => PointsCubit(sl()))
    // Selected family + remembered filters (admin usability only). Dropped
    // whenever nobody is signed in, so nothing leaks to the next account.
    ..registerLazySingleton<FamilyContext>(() {
      final c = FamilyContext();
      sl<AuthBloc>().stream.listen((s) {
        if (s.user == null) {
          c.clear();
          // Family-specific caches never outlive the account.
          sl<HomeConfigCubit>().clear();
        }
      });
      return c;
    });

  PagedAsyncCubit.scope = sl<SessionScope>();
  _bindSession();
  sl<MediaLibrary>(); // wires uploaded-image bytes into AppImage
}

/// Keeps [SessionScope] in step with the signed-in user, and wipes protected
/// caches when the account, its role or its family changes underneath us.
void _bindSession() {
  final scope = sl<SessionScope>();
  final auth = sl<AuthBloc>();
  String? sig;
  String? syncedFor;
  void apply(AuthState st) {
    final u = st.user;
    if (u == null) {
      sig = null;
      syncedFor = null;
      if (scope.isActive) scope.end();
      return;
    }
    final next = '${u.id}|${u.role.name}|${u.familyId}|${u.classIds.join(',')}';
    final changedInPlace = sig != null && sig != next && scope.userId == u.id;
    sig = next;
    if (changedInPlace) {
      scope.invalidateAll();
    } else {
      scope.begin(u.id);
    }
    if (syncedFor != u.id) {
      syncedFor = u.id;
      unawaited(sl<RbacStore>().syncFromServer());
    }
  }

  apply(auth.state);
  auth.stream.listen(apply);
  sl<AuthorizationService>().addListener(() => sl<ScopedCache>().invalidatePermissions());
}

/// Repositories are the seam between the app and the ASP.NET Core API: every
/// one of them talks to the backend through the shared [Dio]. There is no
/// local/mock implementation and no silent fallback for a failed call.
void _registerRepositories() {
  assert(
    AppConfig.apiBaseUrl.isNotEmpty,
    'API_BASE_URL is required. Run with --dart-define-from-file=env/production.emulator.json '
    '(Android emulator, local API on :5299) or use the matching JSON file in env/; '
    'see env/README.md (in Android Studio add it under Additional run args).',
  );
  sl
    ..registerLazySingleton<AuthRepository>(
      () => RemoteAuthRepository(sl<Dio>(), sl<TokenStore>(), deviceId: 'saleeb-${AppFlavor.current.id}'),
    )
    ..registerLazySingleton<StudentRegistrationRepository>(
      () => RemoteStudentRegistrationRepository(sl<Dio>()),
    )
    ..registerLazySingleton<LegalRepository>(() => RemoteLegalRepository(sl<Dio>()))
    ..registerLazySingleton<AccountDeletionRepository>(
      () => RemoteAccountDeletionRepository(sl<Dio>()),
    )
    ..registerSingleton<ClipboardService>(const SystemClipboardService())
    ..registerLazySingleton<AccountsRepository>(() => RemoteAccountsRepository(sl<Dio>()))
    ..registerLazySingleton<ResetRepository>(() => RemoteResetRepository(sl<Dio>()))
    ..registerLazySingleton<AttendanceRepository>(
      () => RemoteAttendanceRepository(sl<Dio>(), () => sl<AuthBloc>().state.user?.familyId),
    )
    ..registerLazySingleton<NotificationsRepository>(
      () => RemoteNotificationsRepository(sl<Dio>()),
    )
    ..registerLazySingleton<ProfileRepository>(
      () => RemoteProfileRepository(sl<Dio>(), () => sl<AuthBloc>().state.user?.id),
    )
    ..registerLazySingleton<HomeRepository>(
      () => RemoteHomeRepository(
        sl<Dio>(),
        familyId: () => sl<AuthBloc>().state.user?.familyId,
        displayName: () => sl<AuthBloc>().state.user?.displayName ?? '',
        deduper: sl<RequestDeduper>(),
      ),
    )
    ..registerLazySingleton<PointsRepository>(() => sl<RemoteRewardsRepository>())
    ..registerLazySingleton<RemoteRewardsRepository>(() => RemoteRewardsRepository(sl<Dio>(), () => sl<AuthBloc>().state.user?.familyId))
    ..registerLazySingleton<RewardsRepository>(
      () => sl<RemoteRewardsRepository>(),
    )
    ..registerLazySingleton<CompetitionRepository>(
      () => RemoteCompetitionRepository(sl<Dio>(), () => sl<AuthBloc>().state.user?.familyId),
    )
    ..registerLazySingleton<AboutInfoRepository>(
      () => RemoteAboutInfoRepository(sl<Dio>()),
    )
    ..registerLazySingleton<MyAccountRepository>(() => RemoteMyAccountRepository(sl<Dio>()))
    ..registerLazySingleton<InteractionRepository>(
      () => RemoteInteractionRepository(sl<Dio>(), () => sl<AuthBloc>().state.user?.familyId),
    )
    ..registerLazySingleton<ReelsRepository>(() => RemoteReelsRepository(sl<Dio>()))
    ..registerLazySingleton<RemoteFeedRepository>(() => RemoteFeedRepository(sl<Dio>()))
    ..registerLazySingleton<FeedRepository>(() => sl<RemoteFeedRepository>())
    ..registerLazySingleton<ModerationRepository>(() => sl<RemoteFeedRepository>())
    ..registerLazySingleton<EventAdminRepository>(() => RemoteEventAdminRepository(sl<Dio>(), () => sl<AuthBloc>().state.user?.familyId))
    ..registerLazySingleton<SocialRepository>(() => RemoteSocialRepository(sl<Dio>()))
    ..registerLazySingleton<ChatRepository>(() => RemoteChatRepository(sl<Dio>()))
    ..registerLazySingleton<BibleRepository>(() => AssetBibleRepository(sl()))
    ..registerLazySingleton<AgpeyaRepository>(() => AssetAgpeyaRepository())
    ..registerLazySingleton<EngagementRepository>(
      () => RemoteEngagementRepository(sl<Dio>(), () => sl<AuthBloc>().state.user?.familyId, () => sl<AuthBloc>().state.user?.id),
    )
    ..registerLazySingleton<StaffRepository>(
      () => RemoteStaffRepository(sl<Dio>(), () => sl<AuthBloc>().state.user?.familyId),
    )
    ..registerLazySingleton<UserQrRepository>(
      () => RemoteUserQrRepository(sl<Dio>()),
    );
}

void _registerUseCases() {
  sl
    // auth
    ..registerLazySingleton(() => RestoreSession(sl()))
    ..registerLazySingleton(() => LogIn(sl()))
    ..registerLazySingleton(() => ChangePassword(sl()))
    ..registerLazySingleton(() => RegisterStudent(sl(), extended: sl()))
    ..registerLazySingleton(() => LogOut(sl()))
    ..registerLazySingleton(() => GetGrades(sl()))
    ..registerLazySingleton(() => GetRegistrationGroups(sl()))
    ..registerLazySingleton(() => GetFootballTeams(sl()))
    ..registerLazySingleton(() => RefreshUser(sl()))
    // attendance
    ..registerLazySingleton(() => GetStudentQr(sl()))
    ..registerLazySingleton(() => GetStudentHistory(sl()))
    ..registerLazySingleton(() => GetSessions(sl()))
    ..registerLazySingleton(() => GetSessionDetails(sl()))
    ..registerLazySingleton(() => SetSessionOpen(sl()))
    ..registerLazySingleton(() => ScanAttendance(sl()))
    ..registerLazySingleton(() => MarkAttendanceManually(sl()))
    ..registerLazySingleton(() => GetAssignedStudents(sl()))
    // notifications
    ..registerLazySingleton(() => GetNotifications(sl()))
    ..registerLazySingleton(() => MarkNotificationRead(sl()))
    ..registerLazySingleton(() => MarkAllNotificationsRead(sl()))
    // profile
    ..registerLazySingleton(() => GetStudentProfile(sl()))
    // home / rewards
    ..registerLazySingleton(() => GetStudentHome(sl()))
    ..registerLazySingleton(() => GetPointsBalance(sl()))
    ..registerLazySingleton(() => GetRewards(sl()))
    ..registerLazySingleton(() => GetShopCategories(sl()))
    ..registerLazySingleton(() => RedeemReward(sl()))
    ..registerLazySingleton(() => GetLeaderboard(sl()))
    // user QR (any role)
    ..registerLazySingleton(() => GetUserQr(sl<UserQrRepository>()));
}
