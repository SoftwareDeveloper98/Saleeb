import 'package:saleeb_app/features/settings/presentation/diagnostics_screen.dart';
import 'package:saleeb_app/core/config/app_config.dart';
import 'package:saleeb_app/features/accounts/presentation/user_details_page.dart';
import 'package:saleeb_app/features/accounts/presentation/accounts_page.dart';
import 'package:saleeb_app/features/accounts/presentation/change_password_page.dart';
import 'package:saleeb_app/features/accounts/presentation/reset_requests_page.dart';
import 'package:saleeb_app/features/accounts/domain/reset_repository.dart';
import 'package:saleeb_app/features/org/presentation/my_groups_page.dart';
import 'package:saleeb_app/features/org/presentation/org_management_page.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:saleeb_app/features/dashboard/presentation/dash_modules.dart';
import 'package:saleeb_app/features/dashboard/presentation/dashboard_shell.dart';
import 'package:saleeb_app/features/dashboard/presentation/pages/dash_pages.dart';
import 'package:saleeb_app/features/dashboard/presentation/pages/dash_users_page.dart';
import 'package:saleeb_app/features/lucky_wheel/presentation/admin/lucky_wheel_workspace_page.dart';
import 'package:saleeb_app/features/gamification/presentation/admin/gami_workspace_page.dart';
import 'package:saleeb_app/features/gamification/presentation/student/gami_student_pages.dart';
import 'package:saleeb_app/features/community/presentation/pages/saved_page.dart';
import 'package:saleeb_app/features/community/presentation/widgets/feed_video_tile.dart';
import 'package:saleeb_app/features/my_account/domain/my_account_repository.dart' show MyAccountView;
import 'package:saleeb_app/features/my_account/presentation/edit_account_page.dart';
import 'package:saleeb_app/features/my_account/presentation/my_account_page.dart';
import 'package:saleeb_app/features/my_account/presentation/student_profile_preferences_page.dart';
import 'package:saleeb_app/features/my_account/presentation/profile_layout_admin_page.dart';
import 'package:saleeb_app/features/community/presentation/pages/community_management_page.dart';
import 'package:saleeb_app/features/shop/presentation/admin/shop_workspace_page.dart';
import 'package:saleeb_app/features/lucky_wheel/presentation/admin/lw_routes.dart';
import 'package:saleeb_app/features/lucky_wheel/presentation/admin/wheel_admin_pages.dart';
import 'package:saleeb_app/features/lucky_wheel/presentation/lucky_wheel_page.dart';
import 'package:saleeb_app/features/seasons/presentation/admin/season_content_page.dart';
import 'package:saleeb_app/features/seasons/presentation/admin/season_theme_editor_page.dart';
import 'package:saleeb_app/features/seasons/presentation/admin/season_themes_page.dart';
import 'package:saleeb_app/features/seasons/presentation/admin/seasons_admin_page.dart';
import 'package:saleeb_app/features/seasons/presentation/admin/seasons_calendar_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/features/onboarding/domain/onboarding_repository.dart';
import 'package:saleeb_app/features/families/presentation/families_pages.dart';
import 'package:saleeb_app/features/dashboard/presentation/pages/dash_dialogs_page.dart';
import 'package:saleeb_app/features/family_content/presentation/content_hub_page.dart';
import 'package:saleeb_app/features/family_content/presentation/content_redirect.dart';
import 'package:saleeb_app/features/family_content/presentation/content_workspace_page.dart';
import 'package:saleeb_app/features/dashboard/presentation/pages/dash_onboarding_page.dart';
import 'package:saleeb_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:saleeb_app/features/auth/presentation/cubit/forgot_password_cubit.dart';
import 'package:saleeb_app/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:saleeb_app/app/auth_refresh_listenable.dart';
import 'package:saleeb_app/app/route_guard.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/app/shells.dart';
import 'package:saleeb_app/core/storage/local_storage.dart';
import 'package:saleeb_app/core/widgets/animations.dart';
import 'package:saleeb_app/core/widgets/swipe_page_view.dart';
import 'package:saleeb_app/features/agpeya/presentation/pages/agpeya_pages.dart';
import 'package:saleeb_app/features/agpeya/presentation/pages/other_prayers_page.dart';
import 'package:saleeb_app/features/bible/presentation/pages/bible_pages.dart';
import 'package:saleeb_app/features/chat/domain/chat_domain.dart';
import 'package:saleeb_app/features/chat/presentation/cubit/chat_cubits.dart';
import 'package:saleeb_app/features/chat/presentation/pages/chat_pages.dart';
import 'package:saleeb_app/features/community/domain/feed_domain.dart';
import 'package:saleeb_app/features/community/presentation/cubit/feed_cubits.dart';
import 'package:saleeb_app/features/community/presentation/pages/feed_page.dart';
import 'package:saleeb_app/features/shop/presentation/student/shop_page.dart';
import 'package:saleeb_app/features/shop/presentation/student/shop_detail_pages.dart';
import 'package:saleeb_app/features/social/presentation/profile_pages.dart';
import 'package:saleeb_app/features/social/presentation/avatar_approval_page.dart';
import 'package:saleeb_app/features/community/presentation/pages/post_detail_page.dart';
import 'package:saleeb_app/features/engagement/presentation/pages/events_pages.dart';
import 'package:saleeb_app/features/settings/presentation/pages/more_pages.dart';
import 'package:saleeb_app/features/seasons/presentation/season_gallery_page.dart';
import 'package:saleeb_app/features/staff/presentation/pages/staff_pages.dart';
import 'package:saleeb_app/core/permissions/authorization_service.dart';
import 'package:saleeb_app/features/internal_onboarding/presentation/tour_replay_page.dart';
import 'package:saleeb_app/features/management/presentation/events_management_page.dart';
import 'package:saleeb_app/features/management/presentation/moderation_management_page.dart';
import 'package:saleeb_app/features/dashboard/presentation/pages/dash_permissions_page.dart';
import 'package:saleeb_app/features/media/presentation/media_library_page.dart';
import 'package:saleeb_app/features/permissions/presentation/access_control_page.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/features/attendance/domain/entities/scan_outcome.dart';
import 'package:saleeb_app/features/attendance/domain/usecases/attendance_usecases.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/assigned_students_cubit.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/scanner_cubit.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/session_detail_cubit.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/sessions_cubit.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/student_history_cubit.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/student_qr_cubit.dart';
import 'package:saleeb_app/features/attendance/presentation/pages/attendance_history_page.dart';
import 'package:saleeb_app/features/attendance/presentation/pages/scan_result_page.dart';
import 'package:saleeb_app/features/attendance/presentation/pages/scanner_page.dart';
import 'package:saleeb_app/features/attendance/presentation/pages/servant_students_page.dart';
import 'package:saleeb_app/features/attendance/presentation/pages/session_detail_page.dart';
import 'package:saleeb_app/features/attendance/presentation/pages/sessions_page.dart';
import 'package:saleeb_app/features/attendance/presentation/pages/student_qr_page.dart';
import 'package:saleeb_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:saleeb_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:saleeb_app/features/auth/presentation/cubit/login_cubit.dart';
import 'package:saleeb_app/features/auth/presentation/cubit/register_cubit.dart';
import 'package:saleeb_app/features/auth/presentation/pages/login_page.dart';
import 'package:saleeb_app/features/auth/presentation/pages/register_page.dart';
import 'package:saleeb_app/features/legal/domain/repositories/legal_repository.dart';
import 'package:saleeb_app/features/home/domain/usecases/get_student_home.dart';
import 'package:saleeb_app/features/home/presentation/cubit/servant_home_cubit.dart';
import 'package:saleeb_app/features/home/presentation/cubit/student_home_cubit.dart';
import 'package:saleeb_app/features/home/presentation/pages/servant_home_page.dart';
import 'package:saleeb_app/features/home/presentation/pages/student_home_page.dart';
import 'package:saleeb_app/features/missed/presentation/pages/missed_page.dart';
import 'package:saleeb_app/features/notifications/domain/entities/app_notification.dart';
import 'package:saleeb_app/features/notifications/presentation/pages/notifications_page.dart';
import 'package:saleeb_app/features/onboarding/presentation/cubit/onboarding_cubit.dart';
import 'package:saleeb_app/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:saleeb_app/features/placeholder/presentation/pages/coming_soon_page.dart';
import 'package:saleeb_app/features/profile/presentation/pages/servant_profile_page.dart';
import 'package:saleeb_app/features/reels/domain/reels_domain.dart';
import 'package:saleeb_app/features/reels/presentation/cubit/reels_cubit.dart';
import 'package:saleeb_app/features/reels/presentation/pages/reels_page.dart';
import 'package:saleeb_app/features/splash/presentation/cubit/splash_cubit.dart';
import 'package:saleeb_app/features/splash/presentation/pages/splash_page.dart';
import 'package:saleeb_app/features/user_qr/domain/usecases/get_user_qr.dart';
import 'package:saleeb_app/features/user_qr/presentation/cubit/user_qr_cubit.dart';
import 'package:saleeb_app/features/user_qr/presentation/pages/user_qr_page.dart';

/// All navigation. Role rules live in [redirect] so no screen can be reached
/// by the wrong role, even through a deep link.
abstract final class AppRouter {
  /// See [RouteGuard.redirect] (kept here for call-site readability).
  static String? redirect(AuthState auth, String location, [String? from]) =>
      RouteGuard.redirect(auth, location, from: from);


  /// A pushed page with the shared fade+slide transition. The builder may take
  /// just the context or the context and the route state.
  static GoRoute _page(String path, Widget Function(BuildContext) builder) {
    return GoRoute(
      path: path,
      pageBuilder: (context, state) =>
          fadeSlidePage(builder(context), key: state.pageKey, name: state.name),
    );
  }

  static GoRoute _pageS(
    String path,
    Widget Function(BuildContext, GoRouterState) builder,
  ) {
    return GoRoute(
      path: path,
      pageBuilder: (context, state) => fadeSlidePage(
        builder(context, state),
        key: state.pageKey,
        name: state.name,
      ),
    );
  }

  static GoRouter create(AuthBloc auth) {
    String studentId(BuildContext c) => c.me.id;

    return GoRouter(
      initialLocation: AppRoutes.splash,
      refreshListenable: Listenable.merge([StreamRefreshListenable(auth.stream), sl<AuthorizationService>()]),
      observers: [feedVideoRouteObserver],
      redirect: (context, state) => redirect(
        auth.state,
        state.uri.path,
        state.uri.queryParameters['from'],
      ),
      routes: [
        if (kDebugMode && AppConfig.enableLogging)
          _page(AppRoutes.diagnostics, (_) => const DiagnosticsScreen()),
        GoRoute(
          path: AppRoutes.splash,
          builder: (_, _) => BlocProvider(
            create: (_) =>
                SplashCubit(authBloc: auth, storage: sl<LocalStorage>(), onboarding: sl<OnboardingRepository>())
                  ..start(),
            child: const SplashPage(),
          ),
        ),
        GoRoute(
          path: AppRoutes.onboarding,
          builder: (_, _) => BlocProvider(
            create: (_) => OnboardingCubit(sl<LocalStorage>(), sl<OnboardingRepository>()),
            child: const OnboardingPage(),
          ),
        ),
        GoRoute(
          path: AppRoutes.forgotPassword,
          builder: (_, _) => BlocProvider(
            create: (_) => ForgotPasswordCubit(sl<AuthRepository>(), sl<ResetRepository>()),
            child: const ForgotPasswordPage(),
          ),
        ),
        GoRoute(
          path: AppRoutes.login,
          builder: (_, _) => BlocProvider(
            create: (_) => LoginCubit(logIn: sl<LogIn>()),
            child: const LoginPage(),
          ),
        ),
        GoRoute(
          path: AppRoutes.register,
          builder: (_, _) => BlocProvider(
            create: (_) => RegisterCubit(
              register: sl<RegisterStudent>(),
              getGrades: sl<GetGrades>(),
              getFootballTeams: sl<GetFootballTeams>(),
              getGroups: sl<GetRegistrationGroups>(),
              legalRepository: sl<LegalRepository>(),
            )..loadRegistrationOptions(),
            child: const RegisterPage(),
          ),
        ),

        // ---------------- Web dashboard (all staff roles, RBAC-guarded) ----------------
        ShellRoute(
          builder: (_, state, child) => DashboardShell(location: state.uri.path, child: child),
          routes: [
            _page(DashRoutes.home, (_) => const DashOverviewPage()),
            _page(DashRoutes.users, (_) => const DashUsersPage()),
            _page(DashRoutes.families, (_) => const DashFamiliesPage()),
            _pageS('/dash/families/:id', (_, st) => FamilyWorkspacePage(familyId: st.pathParameters['id']!)),
            _pageS('/dash/families/:id/:section', (_, st) => FamilyWorkspacePage(familyId: st.pathParameters['id']!, section: st.pathParameters['section']!)),
            _page(DashRoutes.classes, (_) => const DashGroupsPage(families: false)),
            _page(DashRoutes.attendance, (_) => const DashAttendancePage()),
            _page(DashRoutes.analytics, (_) => const DashAnalyticsPage()),
            _page(DashRoutes.events, (_) => const EventsManagementPage(embedded: true)),
            _page(DashRoutes.shop, (_) => const ShopHubPage()),
            _pageS('/dash/shop/:id', (_, st) => ShopWorkspacePage(familyId: st.pathParameters['id']!)),
            _page(DashRoutes.competitions, (_) => const GamiAdminHubPage()),
            _pageS('/dash/competitions/:id', (_, st) => GamiWorkspacePage(familyId: st.pathParameters['id']!)),
            _pageS('/dash/competitions/:id/:section', (_, st) => GamiWorkspacePage(familyId: st.pathParameters['id']!, section: st.pathParameters['section'])),
            _pageS('/dash/shop/:id/:section', (_, st) => ShopWorkspacePage(familyId: st.pathParameters['id']!, section: st.pathParameters['section'])),
            _page(DashRoutes.moderation, (_) => const ModerationManagementPage(embedded: true)),
            _page(DashRoutes.community, (_) => const CommunityManagementPage(embedded: true)),
            _page(DashRoutes.profileLayout, (_) => const ProfileLayoutAdminPage(embedded: true)),
            _page(
              DashRoutes.seasons,
              (_) => const DashToolHubPage(moduleId: 'seasons', icon: Icons.palette_outlined, targets: [('dash.hub.manageSeasons', AppRoutes.staffSeasons)]),
            ),
            // Hot Campaigns are a mode of the family Lucky Wheel now.
            _page(DashRoutes.hotCampaigns, (_) => const LuckyWheelHubPage()),
            _page(DashRoutes.org, (_) => const OrgManagementPage(embedded: true)),
            _page(DashRoutes.accounts, (_) => const AccountsPage(embedded: true)),
            _pageS('/dash/accounts/:id', (_, s) => UserDetailsPage(userId: s.pathParameters['id']!, embedded: true)),
            _page(DashRoutes.resets, (_) => const ResetRequestsPage(embedded: true)),
            _page(LwRoutes.hub, (_) => const LuckyWheelHubPage()),
            _pageS('/dash/wheel/:id', (_, st) => LuckyWheelWorkspacePage(familyId: st.pathParameters['id']!)),
            _pageS('/dash/wheel/:id/:section', (_, st) => LuckyWheelWorkspacePage(familyId: st.pathParameters['id']!, section: st.pathParameters['section'])),
            _pageS('/dash/wheel-editor/:id', (_, s) => WheelEditorPage(wheelId: s.pathParameters['id']!)),
            _page(DashRoutes.roles, (_) => const DashRolesPage()),
            _page(DashRoutes.app, (_) => const DashAppSettingsPage()),
            _page(DashRoutes.dialogs, (_) => const DashDialogsPage()),
            _page(DashRoutes.homePage, (_) => const ContentRedirect(area: 'home')),
            _page(DashRoutes.onboarding, (_) => const DashOnboardingPage()),
            _page(DashRoutes.permissions, (_) => const DashPermissionsPage()),
            _page(DashRoutes.access, (_) => const AccessControlPage()),
            _page(DashRoutes.media, (_) => const MediaLibraryPage()),
            _page(DashRoutes.tours, (_) => const ContentRedirect(area: 'intro')),
            _page(ContentRoutes.hub, (_) => const ContentHubPage()),
            _pageS('/dash/content/:id', (_, st) => ContentWorkspacePage(familyId: st.pathParameters['id']!)),
            _pageS('/dash/content/:id/:area', (_, st) => ContentWorkspacePage(familyId: st.pathParameters['id']!, area: st.pathParameters['area'])),
            _pageS('/dash/content/:id/:area/:section', (_, st) => ContentWorkspacePage(familyId: st.pathParameters['id']!, area: st.pathParameters['area'], section: st.pathParameters['section'])),
          ],
        ),

        // ---------------- Student shell ----------------
        StatefulShellRoute(
          navigatorContainerBuilder: (_, shell, children) => SwipePageView(
            currentIndex: shell.currentIndex,
            onPageChanged: (index) => shell.goBranch(index),
            children: children,
          ),
          builder: (_, _, shell) => StudentShell(navigationShell: shell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.studentHome,
                  builder: (context, _) => BlocProvider(
                    create: (_) => StudentHomeCubit(
                      studentId: studentId(context),
                      getHome: sl<GetStudentHome>(),
                    )..load(),
                    child: const StudentHomePage(),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.studentCompetition,
                  // The Competition tab is the family Competitions & Achievements hub.
                  builder: (context, _) => const GamiHubPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.studentReels,
                  builder: (context, _) => BlocProvider(
                    create: (_) => ReelsCubit(viewer: context.me, repo: sl<ReelsRepository>())..load(),
                    child: const ReelsPage(asTab: true),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.studentShop,
                  builder: (_, _) => const FamilyShopPage(),
                  routes: [
                    GoRoute(path: 'wallet', builder: (_, _) => const ShopWalletPage()),
                    GoRoute(path: 'orders', builder: (_, _) => const ShopOrdersPage()),
                  ],
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.studentAccount,
                  builder: (context, _) => const MyAccountPage(),
                ),
              ],
            ),
          ],
        ),

        // Student pushed pages
        GoRoute(
          path: AppRoutes.studentNotifications,
          builder: (_, _) => const NotificationsPage(isStudent: true),
        ),
        GoRoute(
          path: AppRoutes.notificationDetail,
          builder: (_, state) => NotificationDetailPage(
            notification: state.extra! as AppNotification,
          ),
        ),
        GoRoute(
          path: AppRoutes.studentQr,
          builder: (context, _) => BlocProvider(
            create: (_) => StudentQrCubit(
              studentId: studentId(context),
              getStudentQr: sl<GetStudentQr>(),
            )..load(),
            child: const StudentQrPage(),
          ),
        ),
        GoRoute(
          path: AppRoutes.attendanceHistory,
          builder: (context, _) => BlocProvider(
            create: (_) => StudentHistoryCubit(
              studentId: studentId(context),
              getHistory: sl<GetStudentHistory>(),
            )..load(),
            child: const AttendanceHistoryPage(),
          ),
        ),
        GoRoute(
          path: AppRoutes.missed,
          builder: (context, _) => BlocProvider(
            create: (_) => StudentHistoryCubit(
              studentId: studentId(context),
              getHistory: sl<GetStudentHistory>(),
            )..load(),
            child: const MissedPage(),
          ),
        ),
        GoRoute(path: AppRoutes.bible, redirect: (_, _) => AppRoutes.bibleHome),
        GoRoute(path: AppRoutes.community, redirect: (_, _) => AppRoutes.feed),
        GoRoute(
          path: AppRoutes.studentProfilePreferences,
          redirect: (context, _) => context.me.isStudent ? null : AppRoutes.servantHome,
          builder: (_, _) => const StudentProfilePreferencesPage(),
        ),
        GoRoute(
          path: AppRoutes.editProfile,
          redirect: (context, state) => context.me.isStudent ? AppRoutes.studentAccount : null,
          builder: (context, state) => EditAccountPage(view: state.extra! as MyAccountView),
        ),
        GoRoute(
          path: AppRoutes.comingSoon,
          builder: (_, state) => ComingSoonPage(
            title: (state.extra as String?) ?? AppRoutes.comingSoon,
          ),
        ),


        // ---------------- Shared pages (any signed-in role) ----------------
        _page(AppRoutes.more, (_) => const MorePage()),
        _page(AppRoutes.settings, (_) => const SettingsPage()),
        _page(AppRoutes.myInfo, (ctx) => UserDetailsPage(userId: ctx.me.id, self: true)),
        _page(AppRoutes.about, (_) => const AboutPage()),
        _page(AppRoutes.seasonGallery, (_) => const SeasonGalleryPage()),
        _page(
          AppRoutes.feed,
          (c) => BlocProvider(
            create: (_) => FeedCubit(viewer: c.me, repo: sl<FeedRepository>())..load(),
            child: const FeedPage(),
          ),
        ),
        GoRoute(path: AppRoutes.ifeeh, redirect: (_, _) => AppRoutes.feed),
        _pageS(
          '/shared/community/post/:id',
          (c, s) => BlocProvider(
            create: (_) => ThreadCubit(viewer: c.me, repo: sl<FeedRepository>(), postId: s.pathParameters['id']!)..load(),
            child: const PostDetailPage(),
          ),
        ),
        _page(
          AppRoutes.chat,
          (c) => BlocProvider(
            create: (_) => ConversationsCubit(viewer: c.me, repo: sl<ChatRepository>())..load(),
            child: const ConversationsPage(),
          ),
        ),
        _page(
          AppRoutes.chatNew,
          (c) => BlocProvider(
            create: (_) => ContactsCubit(viewer: c.me, repo: sl<ChatRepository>())..load(),
            child: const NewChatPage(),
          ),
        ),
        _pageS(
          '/shared/chat/:id',
          (c, s) => BlocProvider(
            create: (_) => ChatRoomCubit(viewer: c.me, repo: sl<ChatRepository>(), conversationId: s.pathParameters['id']!)..load(),
            child: const ChatRoomPage(),
          ),
        ),
        _page(
          AppRoutes.reelsFeed,
          (c) => BlocProvider(
            create: (_) => ReelsCubit(viewer: c.me, repo: sl<ReelsRepository>())..load(),
            child: const ReelsPage(),
          ),
        ),
        _page(
          AppRoutes.reelUpload,
          (c) => BlocProvider(
            create: (_) => UploadCubit(viewer: c.me, repo: sl<ReelsRepository>()),
            child: const ReelUploadPage(),
          ),
        ),
        _pageS(
          '/shared/reels/:id',
          (c, s) => BlocProvider(
            create: (_) => ReelsCubit(viewer: c.me, repo: sl<ReelsRepository>(), initialId: s.pathParameters['id'])..load(),
            child: ReelsPage(initialId: s.pathParameters['id']),
          ),
        ),
        _page(AppRoutes.saved, (_) => const SavedPage()),
        _page(
          AppRoutes.userQr,
          (_) => BlocProvider(
            create: (_) => UserQrCubit(sl<GetUserQr>())..load(),
            child: const UserQrPage(),
          ),
        ),
        _page(AppRoutes.bibleHome, (_) => const BibleHomePage()),
        _page(AppRoutes.bibleSearch, (_) => const BibleSearchPage()),
        _page(AppRoutes.bibleBookmarks, (_) => const BibleBookmarksPage()),
        _pageS('/shared/bible/:code', (_, s) => BibleBookPage(code: s.pathParameters['code']!)),
        _pageS(
          '/shared/bible/:code/:chapter',
          (_, s) => BibleChapterPage(
            code: s.pathParameters['code']!,
            chapter: int.tryParse(s.pathParameters['chapter']!) ?? 1,
            verse: int.tryParse(s.uri.queryParameters['v'] ?? ''),
          ),
        ),
        _page(AppRoutes.agpeya, (_) => const AgpeyaPage()),
        _page(AppRoutes.agpeyaOtherPrayers, (_) => const AgpeyaOtherPrayersPage()),
        _pageS('/shared/agpeya/:hour', (_, s) => AgpeyaHourPage(hourId: s.pathParameters['hour']!)),
        _page(AppRoutes.events, (_) => const EventsPage()),
        _page(AppRoutes.tours, (_) => const TourReplayPage()),
        _pageS('/shared/events/:id', (_, s) => EventDetailPage(id: s.pathParameters['id']!)),
        _page(AppRoutes.achievements, (_) => const GamiAchievementsPage()),
        _page(AppRoutes.challenges, (_) => const GamiChallengesPage()),
        _pageS(AppRoutes.spin, (_, s) => LuckyWheelPage(hotCampaignId: s.uri.queryParameters['hot'])),
        GoRoute(path: AppRoutes.offers, redirect: (_, _) => ShopRoutes.home),
        GoRoute(path: AppRoutes.redemptions, redirect: (_, _) => ShopRoutes.orders),
        GoRoute(path: '/shared/redemptions/:id', redirect: (_, _) => ShopRoutes.orders),
        _pageS('/shared/shop/:id', (_, s) => ShopProductPage(id: s.pathParameters['id']!)),
        _pageS('/shared/gami/challenge/:id', (_, s) => GamiChallengePage(id: s.pathParameters['id']!)),
        _pageS('/shared/gami/competition/:id', (_, s) => GamiCompetitionPage(id: s.pathParameters['id']!)),
        _pageS('/shared/profile/:id', (_, s) => SocialProfilePage(id: s.pathParameters['id']!)),
        _page(AppRoutes.friends, (_) => const FriendsPage()),

        // ---------------- Staff pages (guarded by Rbac in RouteGuard) ----------------
        _page(AppRoutes.staffTools, (_) => const StaffToolsPage()),
        _page(AppRoutes.staffStudents, (_) => const StaffStudentsPage()),
        _pageS('/staff/students/:id', (_, s) => StaffStudentPage(id: s.pathParameters['id']!)),
        _page(AppRoutes.staffFamilies, (_) => const StaffGroupsPage.families()),
        _pageS('/staff/families/:id', (_, s) => StaffGroupPage.family(id: s.pathParameters['id']!)),
        _page(AppRoutes.staffClasses, (_) => const StaffGroupsPage.classes()),
        _pageS('/staff/classes/:id', (_, s) => StaffGroupPage.classDetail(id: s.pathParameters['id']!)),
        _page(AppRoutes.staffEvents, (_) => const EventsManagementPage()),
        _page(AppRoutes.staffShop, (_) => const ShopHubPage()),
        _page(AppRoutes.staffCompetitions, (_) => const GamiAdminHubPage()),
        _page(AppRoutes.staffHotCampaigns, (_) => const LuckyWheelHubPage()),
        _page(AppRoutes.staffOrg, (_) => const OrgManagementPage()),
        _page(AppRoutes.staffAccess, (_) => const AccessControlPage()),
        _page(AppRoutes.staffMedia, (_) => const MediaLibraryPage()),
        _page(AppRoutes.staffAccounts, (_) => const AccountsPage()),
        _pageS('/staff/accounts/:id', (_, s) => UserDetailsPage(userId: s.pathParameters['id']!)),
        _page(AppRoutes.staffResets, (_) => const ResetRequestsPage()),
        _page(AppRoutes.changePassword, (_) => const ChangePasswordPage()),
        _page(AppRoutes.staffMyGroups, (_) => const MyGroupsPage()),
        _page(AppRoutes.staffSeasons, (_) => const SeasonsAdminPage()),
        _page(AppRoutes.staffSeasonThemes, (_) => const SeasonThemesPage()),
        _page(AppRoutes.staffSeasonCalendar, (_) => const SeasonsCalendarPage()),
        _pageS('/staff/seasons/theme/:id', (_, s) => SeasonThemeEditorPage(themeId: s.pathParameters['id']!)),
        _pageS('/staff/seasons/content/:id', (_, s) => SeasonContentPage(seasonId: s.pathParameters['id']!)),
        _page(AppRoutes.moderation, (_) => const ModerationManagementPage()),
        _page(AppRoutes.staffCommunity, (_) => const CommunityManagementPage()),
        _page(AppRoutes.staffProfileLayout, (_) => const ProfileLayoutAdminPage()),
        _page(AppRoutes.staffAvatarReviews, (_) => const AvatarApprovalPage()),

        // ---------------- Servant shell ----------------
        StatefulShellRoute(
          navigatorContainerBuilder: (_, shell, children) => SwipePageView(
            currentIndex: shell.currentIndex,
            onPageChanged: (index) => shell.goBranch(index),
            children: children,
          ),
          builder: (_, _, shell) => ServantShell(navigationShell: shell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.servantHome,
                  builder: (context, _) => BlocProvider(
                    create: (_) => ServantHomeCubit(
                      servantId: studentId(context),
                      getSessions: sl<GetSessions>(),
                      getStudents: sl<GetAssignedStudents>(),
                    )..load(),
                    child: const ServantHomePage(),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.servantStudents,
                  builder: (context, _) => BlocProvider(
                    create: (_) => AssignedStudentsCubit(
                      servantId: studentId(context),
                      getStudents: sl<GetAssignedStudents>(),
                    )..load(),
                    child: const ServantStudentsPage(),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.servantAttendance,
                  builder: (context, _) => BlocProvider(
                    create: (_) => SessionsCubit(
                      servantId: studentId(context),
                      getSessions: sl<GetSessions>(),
                    )..load(),
                    child: const SessionsPage(),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.servantNotifications,
                  builder: (_, _) =>
                      const NotificationsPage(asTab: true, isStudent: false),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.servantProfile,
                  builder: (_, _) => const ServantProfilePage(),
                ),
              ],
            ),
          ],
        ),

        // Servant pushed pages
        GoRoute(
          path: '/servant/session/:id',
          builder: (context, state) => BlocProvider(
            create: (_) => SessionDetailCubit(
              sessionId: state.pathParameters['id']!,
              servantId: studentId(context),
              getDetails: sl<GetSessionDetails>(),
              setSessionOpen: sl<SetSessionOpen>(),
              markManually: sl<MarkAttendanceManually>(),
            )..load(),
            child: const SessionDetailPage(),
          ),
        ),
        GoRoute(
          path: '/servant/session/:id/scan',
          builder: (context, state) => BlocProvider(
            create: (_) => ScannerCubit(
              sessionId: state.pathParameters['id']!,
              servantId: studentId(context),
              scanAttendance: sl<ScanAttendance>(),
            ),
            child: const ScannerPage(),
          ),
        ),
        GoRoute(
          path: AppRoutes.scanResult,
          builder: (_, state) =>
              ScanResultPage(outcome: state.extra! as ScanOutcome),
        ),
        GoRoute(
          path: AppRoutes.servantNotificationDetail,
          builder: (_, state) => NotificationDetailPage(
            notification: state.extra! as AppNotification,
          ),
        ),
      ],
    );
  }
}
