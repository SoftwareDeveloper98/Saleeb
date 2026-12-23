import 'package:flutter/foundation.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/gamification/domain/gami_core.dart';
import 'package:saleeb_app/features/gamification/domain/ranking.dart';

/// A student as the boards show them (no private facts).
class PersonLite {
  const PersonLite({required this.id, required this.name, this.avatar, this.groupName = ''});

  final String id;
  final String name;
  final String? avatar;
  final String groupName;
}

class BoardRow {
  const BoardRow({required this.person, required this.entry, required this.total, this.isMe = false});

  final PersonLite person;
  final RankEntry entry;

  /// All-time competition points (for "total points where relevant").
  final int total;
  final bool isMe;
}

class LeaderboardData {
  const LeaderboardData({required this.rows, required this.range, this.me});

  final List<BoardRow> rows;
  final PeriodRange range;
  final BoardRow? me;
}

/// A group (and its stage) the manager may target.
class GroupLite {
  const GroupLite({required this.id, required this.name, required this.stageId, required this.stageName, this.studentCount = 0});

  final String id;
  final String name;
  final String stageId;
  final String stageName;
  final int studentCount;
}

class ManagerScope {
  const ManagerScope({required this.wholeFamily, required this.groups, required this.allGroups});

  /// May target the whole family / any group / other families.
  final bool wholeFamily;

  /// Groups the manager may target.
  final List<GroupLite> groups;

  /// Every group of the family (display only).
  final List<GroupLite> allGroups;
}

enum MyState { notJoined, joined, inProgress, submitted, underReview, rejected, completed, expired, cancelled }

class ChallengeView {
  const ChallengeView({required this.challenge, required this.status, required this.state, this.participation, this.submission, this.joined = 0, this.categoryName = '', this.full = false});

  final Challenge challenge;
  final GStatus status;
  final MyState state;
  final ChallengeParticipation? participation;
  final ChallengeSubmission? submission;
  final int joined;
  final String categoryName;
  final bool full;

  bool get canJoin => state == MyState.notJoined && status == GStatus.active && !full;
  bool get canSubmit => status == GStatus.active && (state == MyState.joined || state == MyState.inProgress || (state == MyState.rejected && challenge.allowResubmit));
}

class SubmissionView {
  const SubmissionView({required this.submission, required this.challenge, required this.student, this.reviewerName = ''});

  final ChallengeSubmission submission;
  final Challenge challenge;
  final PersonLite student;
  final String reviewerName;
}

class StudentOverview {
  const StudentOverview({
    required this.config,
    required this.activeChallenges,
    required this.myCompetitions,
    required this.weekPoints,
    required this.monthPoints,
    required this.totalPoints,
    this.familyRank,
    this.groupRank,
    required this.recentAchievements,
    required this.deadlines,
    required this.familyTop,
    required this.groupTop,
  });

  final FamilyGamiConfig config;
  final List<ChallengeView> activeChallenges;
  final List<Competition> myCompetitions;
  final int weekPoints;
  final int monthPoints;
  final int totalPoints;
  final int? familyRank;
  final int? groupRank;
  final List<(StudentAchievement, Achievement)> recentAchievements;
  final List<ChallengeView> deadlines;
  final List<BoardRow> familyTop;
  final List<BoardRow> groupTop;
}

class GamiStats {
  const GamiStats({
    this.competitions = 0,
    this.activeCompetitions = 0,
    this.challenges = 0,
    this.activeChallenges = 0,
    this.participants = 0,
    this.students = 0,
    this.pendingReviews = 0,
    this.approved = 0,
    this.rejected = 0,
    this.pointsAwarded = 0,
    this.achievementsGranted = 0,
    this.byCategory = const {},
    this.topStudents = const [],
  });

  final int competitions;
  final int activeCompetitions;
  final int challenges;
  final int activeChallenges;

  /// Students who joined at least one challenge.
  final int participants;
  final int students;
  final int pendingReviews;
  final int approved;
  final int rejected;
  final int pointsAwarded;
  final int achievementsGranted;
  final Map<String, int> byCategory;
  final List<BoardRow> topStudents;

  double get participationRate => students == 0 ? 0 : participants / students;
}

/// Backend seam of Competitions & Achievements. Every call re-checks the
/// signed-in user (family + group scope + permission); the mock does it on
/// the device (NOT security), the real API must repeat every rule.
abstract interface class GamiRepository {
  /// Notifies when anything changed (screens reload).
  Listenable get changes;

  // ---- student ------------------------------------------------------------
  Future<Result<StudentOverview>> overview(AppUser student);
  Future<Result<List<ChallengeView>>> myChallenges(AppUser student);
  Future<Result<ChallengeView>> challengeFor(AppUser student, String challengeId);
  Future<Result<ChallengeView>> join(AppUser student, String challengeId);
  Future<Result<ChallengeView>> submit(AppUser student, String challengeId, {String note = '', String noteEn = '', List<String> evidence = const []});
  Future<Result<ChallengeView>> cancelParticipation(AppUser student, String challengeId);
  Future<Result<List<Competition>>> myCompetitions(AppUser student);
  Future<Result<Competition>> joinCompetition(AppUser student, String competitionId);

  /// Student boards: `group` / `family` scope, or one competition.
  Future<Result<LeaderboardData>> studentBoard(AppUser student, {required bool family, required Period period, String? competitionId});
  Future<Result<List<(StudentAchievement, Achievement)>>> achievementsOf(AppUser viewer, String studentId);
  Future<Result<Set<String>>> joinedCompetitionIds(AppUser student);

  // ---- manager ------------------------------------------------------------
  Future<Result<FamilyGamiConfig>> config(AppUser actor, String familyId);
  Future<Result<void>> saveConfig(AppUser actor, FamilyGamiConfig c);
  Future<Result<ManagerScope>> scope(AppUser actor, String familyId);
  Future<Result<List<Competition>>> competitions(AppUser actor, String familyId);
  Future<Result<Competition>> saveCompetition(AppUser actor, Competition c);
  Future<Result<void>> setCompetitionStatus(AppUser actor, String id, GStatus status);
  Future<Result<void>> deleteCompetition(AppUser actor, String id);
  Future<Result<int>> publishResults(AppUser actor, String competitionId);

  Future<Result<List<Challenge>>> challenges(AppUser actor, String familyId);
  Future<Result<Challenge>> saveChallenge(AppUser actor, Challenge c);
  Future<Result<void>> setChallengeStatus(AppUser actor, String id, GStatus status);
  Future<Result<void>> deleteChallenge(AppUser actor, String id);

  Future<Result<List<SubmissionView>>> submissions(AppUser actor, String familyId);
  Future<Result<void>> review(AppUser actor, String submissionId, {required bool approve, String reason = ''});

  Future<Result<List<Achievement>>> achievementDefs(AppUser actor, String familyId);
  Future<Result<void>> saveAchievement(AppUser actor, Achievement a);
  Future<Result<void>> grantAchievement(AppUser actor, String familyId, String studentId, String achievementId);
  Future<Result<Map<String, int>>> achievementCounts(AppUser actor, String familyId);

  Future<Result<LeaderboardData>> board(AppUser actor, String familyId, {String? groupId, required Period period, String? competitionId});
  Future<Result<LeaderboardData>> globalBoard(AppUser actor, {required Period period});
  Future<Result<List<PersonLite>>> students(AppUser actor, String familyId);

  Future<Result<PointsTx>> distribute(AppUser actor, String familyId, String studentId, int amount, String reason, {String reasonEn = ''});
  Future<Result<PointsTx>> adjust(AppUser actor, String familyId, String studentId, int amount, String reason, {String reasonEn = ''});
  Future<Result<PointsTx>> reverse(AppUser actor, String txId, String reason, {String reasonEn = ''});
  Future<Result<List<PointsTx>>> ledger(AppUser actor, String familyId);

  Future<Result<GamiStats>> stats(AppUser actor, String familyId);
  Future<Result<List<GamiAudit>>> audit(AppUser actor, String familyId);
}
