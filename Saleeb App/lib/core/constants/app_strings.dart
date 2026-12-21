import 'package:saleeb_app/core/l10n/l10n.dart';

/// Shared UI strings, resolved through the active locale (Arabic default).
abstract final class AppStrings {
  static String get appName => tr('app.name');
  static String get appTitle => tr('app.title');
  static String get tagline => tr('common.tagline');
  static String get stafro => tr('common.stafro');

  static String get retry => tr('common.retry');
  static String get cancel => tr('common.cancel');
  static String get confirm => tr('common.confirm');
  static String get save => tr('common.save');
  static String get close => tr('common.close');
  static String get back => tr('common.back');
  static String get search => tr('common.search');
  static String get comingSoon => tr('common.comingSoon.title');

  static String get genericError => tr('common.genericError');
  static String get somethingWentWrong => tr('common.somethingWentWrong');
  static String get networkError => tr('common.networkError');

  // Tabs
  static String get tabHome => tr('common.tab.home');
  static String get tabCompetition => tr('common.tab.competition');
  static String get tabReels => tr('common.tab.reels');
  static String get tabShop => tr('common.tab.shop');
  static String get tabAccount => tr('common.tab.account');
  static String get tabServantHome => tr('common.tab.home');
  static String get tabStudents => tr('common.tab.students');
  static String get tabAttendance => tr('common.tab.attendance');
  static String get tabNotifications => tr('common.tab.notifications');
  static String get tabProfile => tr('common.tab.account');
}
