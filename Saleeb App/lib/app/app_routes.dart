/// Route paths. Students live under `/student`, servants under `/servant`.
abstract final class AppRoutes {
  static const splash = '/';
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';

  // Student shell (bottom navigation branches)
  static const studentHome = '/student/home';
  static const studentCompetition = '/student/competition';
  static const studentReels = '/student/reels';
  static const studentShop = '/student/shop';
  static const studentAccount = '/student/account';

  // Servant shell
  static const servantHome = '/servant/home';
  static const servantStudents = '/servant/students';
  static const servantAttendance = '/servant/attendance';
  static const servantNotifications = '/servant/notifications';
  static const servantProfile = '/servant/profile';

  // Student pushed pages
  static const studentNotifications = '/student/notifications';
  static const notificationDetail = '/student/notifications/detail';
  static const studentQr = '/student/qr';
  static const attendanceHistory = '/student/attendance-history';
  static const bible = '/student/bible';
  static const community = '/student/community';
  static const missed = '/student/missed';
  static const editProfile = '/student/edit-profile';
  static const studentProfilePreferences = '/student/profile-preferences';
  static const rewardConfirm = '/student/shop/confirm';
  static const comingSoon = '/student/soon';

  // Servant pushed pages
  static const servantNotificationDetail = '/servant/notifications/detail';
  static String sessionDetail(String id) => '/servant/session/$id';
  static String sessionScan(String id) => '/servant/session/$id/scan';
  static const scanResult = '/servant/scan-result';

  // ---------------- Shared (any signed-in role) ----------------
  static const more = '/shared/more';
  static const settings = '/shared/settings';
  static const myInfo = '/shared/my-info';
  static const about = '/shared/settings/about';
  static const seasonGallery = '/shared/settings/seasons';
  static const diagnostics = '/debug/diagnostics';
  static const tours = '/shared/tours';
  static const feed = '/shared/community';
  static const ifeeh = '/shared/community/ifeeh';
  static String post(String id) => '/shared/community/post/$id';
  static const chat = '/shared/chat';
  static const chatNew = '/shared/chat/new';
  static String chatRoom(String id) => '/shared/chat/$id';
  static const reelsFeed = '/shared/reels';
  static String reel(String id) => '/shared/reels/$id';
  static const reelUpload = '/shared/reels-upload';
  static const bibleHome = '/shared/bible';
  static const bibleSearch = '/shared/bible-search';
  static const bibleBookmarks = '/shared/bible-bookmarks';
  static String bibleBook(String code) => '/shared/bible/$code';
  static String bibleChapter(String code, int chapter, {int? verse}) =>
      '/shared/bible/$code/$chapter${verse == null ? '' : '?v=$verse'}';
  static const agpeya = '/shared/agpeya';
  static const agpeyaOtherPrayers = '/shared/agpeya/other-prayers';
  static String agpeyaHour(String id) => '/shared/agpeya/$id';
  static const events = '/shared/events';
  static String event(String id) => '/shared/events/$id';
  static const achievements = '/shared/achievements';
  static const challenges = '/shared/challenges';
  static const spin = '/shared/spin';
  static String product(String id) => '/shared/shop/$id';
  static const offers = '/shared/offers';
  static const redemptions = '/shared/redemptions';
  static String coupon(String id) => '/shared/redemptions/$id';
  static String profile(String id) => '/shared/profile/$id';
  static const friends = '/shared/friends';

  // ---------------- Staff tools (permission guarded) ----------------
  static const staffTools = '/staff/tools';
  static const staffStudents = '/staff/students';
  static String staffStudent(String id) => '/staff/students/$id';
  static const staffFamilies = '/staff/families';
  static String staffFamily(String id) => '/staff/families/$id';
  static const staffClasses = '/staff/classes';
  static String staffClass(String id) => '/staff/classes/$id';
  static const staffEvents = '/staff/events';
  static const staffShop = '/staff/shop';
  static const staffCompetitions = '/staff/competitions';
  static const staffSeasons = '/staff/seasons';
  static const staffHotCampaigns = '/staff/hot-campaigns';
  static const staffOrg = '/staff/org';
  static const staffAccess = '/staff/access';
  static const staffMedia = '/staff/media';
  static const staffAccounts = '/staff/accounts';
  static const staffResets = '/staff/resets';
  static const changePassword = '/change-password';
  static const staffMyGroups = '/staff/my-groups';
  static const staffSeasonThemes = '/staff/seasons/themes';
  static const staffSeasonCalendar = '/staff/seasons/calendar';
  static String staffSeasonTheme(String id) => '/staff/seasons/theme/$id';
  static String staffSeasonEdit(String id) => '/staff/seasons/season/$id';
  static String staffSeasonContent(String id) => '/staff/seasons/content/$id';
  static const moderation = '/staff/moderation';
  static const staffCommunity = '/staff/community';
  static const staffProfileLayout = '/staff/profile-layout';
  static const staffAvatarReviews = '/staff/profile-photo-reviews';
  static const saved = '/shared/saved';
  static const userQr = '/shared/qr';

  /// True for paths any signed-in role may open.
  static bool isShared(String location) => location.startsWith('/shared');

  static bool isStaffOnly(String location) => location.startsWith('/staff');

  static String homeFor(bool isStudent) =>
      isStudent ? studentHome : servantHome;
}
