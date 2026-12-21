/// Routes the repository puts in notifications and the UI navigates to.
abstract final class GamiRoutes {
  static const student = '/student/competition';
  static String studentChallenge(String id) => '/shared/gami/challenge/$id';
  static String studentCompetition(String id) => '/shared/gami/competition/$id';
  static const studentAchievements = '/student/competition';

  static const hub = '/dash/competitions';
  static String family(String id) => '/dash/competitions/$id';
  static String section(String id, String section) => '/dash/competitions/$id/$section';
  static String review(String id) => '/dash/competitions/$id/submissions';

  /// Sections of a family workspace, in tab order.
  static const sections = ['overview', 'competitions', 'challenges', 'submissions', 'leaderboards', 'achievements', 'points', 'history', 'analytics', 'settings'];
}
