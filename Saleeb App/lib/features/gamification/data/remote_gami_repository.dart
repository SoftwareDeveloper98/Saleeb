import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/gamification/domain/gami_core.dart';
import 'package:saleeb_app/features/gamification/domain/gami_repository.dart';
import 'package:saleeb_app/features/gamification/domain/ranking.dart';

/// Competitions, challenges, points and achievements against
/// `api/v1/families/{familyId}/gamification/*` and the global
/// `api/v1/gamification/cross-family-competitions*` routes.
///
/// The server owns every rule (scope, one live submission per student, points
/// awarded exactly once on approval, thresholds, `servantMaxPoints`); nothing
/// is simulated locally.
/// Cross-family competitions need `gamification.cross_family_manage` and are
/// stored/updated through the global routes; challenges always belong to one
/// family.
class RemoteGamiRepository implements GamiRepository {
  RemoteGamiRepository(this._dio, {DateTime Function()? now}) : _now = now ?? DateTime.now;

  final Dio _dio;
  final DateTime Function() _now;

  final ValueNotifier<int> _changes = ValueNotifier(0);
  void _touch() => _changes.value++;

  /// Cross-family competition ids seen in server responses (their operations
  /// live under the global `/gamification/cross-family-competitions` routes).
  final Set<String> _crossIds = {};

  @override
  Listenable get changes => _changes;

  String _g(String fam) => 'families/$fam/gamification';
  static const _global = 'gamification';

  Failure _fail(Object e) => apiFailure(
    e,
    business: (api) => switch (api.code) {
      'already_reviewed' => const ValidationFailure('gami.err.alreadyReviewed'),
      'duplicate_submission' || 'submission_exists' => const ValidationFailure('gami.err.alreadySubmitted'),
      'challenge_closed' || 'not_active' || 'competition_closed' => const ValidationFailure('gami.err.closed'),
      'results_published' => const ValidationFailure('gami.err.alreadyPublished'),
      'competition_not_ended' => const ValidationFailure('gami.err.notFinished'),
      _ => null,
    },
  );

  Future<Result<T>> _run<T>(Future<T> Function() body) async {
    try {
      return Result.ok(await body());
    } on _Fail catch (e) {
      return Result.err(e.failure);
    } on Object catch (e) {
      return Result.err(_fail(e));
    }
  }

  Future<List<Map<String, dynamic>>> _all(String path, {Map<String, dynamic>? query}) async {
    final out = <Map<String, dynamic>>[];
    for (var page = 1; page <= 50; page++) {
      final d = (await _dio.get<Map<String, dynamic>>(path, queryParameters: {...?query, 'page': page, 'pageSize': 100})).data!;
      out.addAll([for (final e in (d['items'] as List)) (e as Map).cast<String, dynamic>()]);
      if (d['hasNext'] != true) break;
    }
    return out;
  }

  /// Cross-family competitions of every family (requires
  /// `gamification.cross_family_manage`; callers without it get an empty list).
  Future<List<Map<String, dynamic>>> _crossAll() async {
    try {
      return await _all('$_global/cross-family-competitions');
    } on Object {
      return const [];
    }
  }

  static List<Map<String, dynamic>> _mergeRows(List<Map<String, dynamic>> a, List<Map<String, dynamic>> b) {
    final seen = <String>{};
    final out = <Map<String, dynamic>>[];
    for (final r in [...a, ...b]) {
      if (seen.add('${r['id']}')) out.add(r);
    }
    return out;
  }

  /// Parses a competition DTO and remembers cross-family ids.
  Competition _comp(Map<String, dynamic> j) {
    final c = competitionFrom(j);
    if (c.scope == CompScope.crossFamily) _crossIds.add(c.id);
    return c;
  }

  // --------------------------------------------------------------- mapping
  static DateTime _dt(Object? v) => DateTime.tryParse('$v')?.toUtc() ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);

  static GStatus _status(Object? effective) => switch ('$effective') {
    'draft' => GStatus.draft,
    'scheduled' => GStatus.scheduled,
    'active' => GStatus.active,
    'ended' => GStatus.completed,
    'cancelled' => GStatus.cancelled,
    'paused' => GStatus.paused,
    'archived' => GStatus.archived,
    _ => GStatus.draft,
  };

  static Map<String, dynamic> _extra(Map<String, dynamic> j) => (j['extra'] is Map) ? (j['extra'] as Map).cast<String, dynamic>() : const {};
  static List<String> _strs(Object? v) => [for (final e in (v as List? ?? const [])) '$e'];
  static T _enum<T extends Enum>(List<T> values, Object? name, T fallback) => values.where((e) => e.name == '$name').firstOrNull ?? fallback;

  static Competition competitionFrom(Map<String, dynamic> j) {
    final x = _extra(j);
    final winner = (j['winnerPoints'] as num?)?.toInt() ?? 0;
    var scope = switch ('${j['scope']}') {
      'group' => CompScope.group,
      'groups' => CompScope.groups,
      'crossFamily' => CompScope.crossFamily,
      _ => CompScope.family,
    };
    final groups = _strs(j['groupIds']);
    final families = _strs(j['familyIds']).isNotEmpty ? _strs(j['familyIds']) : _strs(x['familyIds']);
    if (families.length > 1) scope = CompScope.crossFamily;
    final cross = scope == CompScope.crossFamily;
    final prizes = [for (final e in (x['prizePoints'] as List? ?? const [])) (e as num).toInt()];
    return Competition(
      id: '${j['id']}',
      familyId: cross ? crossFamilyId : '${j['familyId']}',
      titleAr: '${j['title']}',
      titleEn: '${x['titleEn'] ?? ''}',
      descAr: '${j['description'] ?? ''}',
      descEn: '${x['descEn'] ?? ''}',
      cover: x['cover'] as String?,
      scope: scope,
      groupIds: cross ? const [] : (scope == CompScope.group ? [if (j['groupId'] != null) '${j['groupId']}'] : groups),
      stageIds: cross ? const [] : _strs(x['stageIds']),
      familyIds: cross ? families : const [],
      managerIds: _strs(x['managerIds']),
      start: _dt(j['startsAt']),
      end: _dt(j['endsAt']),
      status: _status(j['effectiveStatus'] ?? j['status']),
      scoring: _enum(Scoring.values, x['scoring'], Scoring.linked),
      autoEnroll: x['autoEnroll'] != false,
      showLeaderboard: x['showLeaderboard'] != false,
      prizePoints: prizes.isNotEmpty ? prizes : (winner > 0 ? [winner] : const []),
      achievementId: cross ? null : x['achievementId'] as String?,
      milestones: x['milestones'] is List ? [for (final e in (x['milestones'] as List)) (e as num).toInt()] : const [50, 100, 200, 300],
      createdAt: _dt(j['startsAt']),
      resultsPublishedAt: j['resultsPublishedAt'] == null ? null : _dt(j['resultsPublishedAt']),
    );
  }

  static Challenge challengeFrom(Map<String, dynamic> j) {
    final x = _extra(j);
    final groups = _strs(j['groupIds']);
    return Challenge(
      id: '${j['id']}',
      familyId: '${j['familyId']}',
      titleAr: '${j['title']}',
      titleEn: '${x['titleEn'] ?? ''}',
      descAr: '${j['description'] ?? ''}',
      descEn: '${x['descEn'] ?? ''}',
      cover: x['cover'] as String?,
      categoryId: '${j['categoryId'] ?? ''}',
      groupIds: groups.isNotEmpty ? groups : [if (j['groupId'] != null) '${j['groupId']}'],
      studentIds: _strs(j['studentIds']),
      competitionId: j['competitionId'] as String?,
      start: _dt(j['startsAt']),
      end: _dt(j['endsAt']),
      requirementsAr: '${x['requirementsAr'] ?? ''}',
      requirementsEn: '${x['requirementsEn'] ?? ''}',
      evidence: _enum(EvidenceKind.values, x['evidence'], EvidenceKind.text),
      points: (j['points'] as num).toInt(),
      shopPoints: (x['shopPoints'] as num?)?.toInt() ?? 0,
      achievementId: x['achievementId'] as String?,
      maxParticipants: (x['maxParticipants'] as num?)?.toInt() ?? 0,
      approvalRequired: j['requiresReview'] != false,
      allowResubmit: x['allowResubmit'] != false,
      status: _status(j['effectiveStatus'] ?? j['status']),
      createdAt: _dt(j['startsAt']),
    );
  }

  /// The API has no "join": an open challenge can be submitted to directly, so
  /// a student without a submission is `joined`.
  static MyState _myState(GStatus st, String? sub) => switch (sub) {
    'approved' => MyState.completed,
    'pending' => MyState.underReview,
    'rejected' => st.isOpen ? MyState.rejected : MyState.expired,
    'cancelled' => MyState.cancelled,
    _ => st.isOpen ? MyState.joined : (st.isFinal ? MyState.expired : MyState.notJoined),
  };

  static ChallengeView viewFrom(Map<String, dynamic> j, {Map<String, String> categories = const {}}) {
    final c = challengeFrom(j);
    return ChallengeView(challenge: c, status: c.status, state: _myState(c.status, j['mySubmissionStatus'] as String?), categoryName: categories[c.categoryId] ?? '');
  }

  static SubStatus _subStatus(String? s) => switch (s) {
    'approved' => SubStatus.approved,
    'rejected' => SubStatus.rejected,
    'cancelled' => SubStatus.cancelled,
    _ => SubStatus.submitted,
  };

  static Achievement achievementFrom(Map<String, dynamic> j, String fam) => Achievement(id: '${j['id']}', familyId: fam, nameAr: '${j['titleAr']}', nameEn: '${j['titleEn'] ?? ''}', icon: (j['icon'] as String?)?.isNotEmpty == true ? j['icon'] as String : 'emoji_events');

  static BoardRow _row(Map<String, dynamic> r, {bool me = false}) => BoardRow(
    person: PersonLite(id: '${r['studentId']}', name: '${r['name']}', avatar: r['avatar'] as String?),
    entry: RankEntry(studentId: '${r['studentId']}', points: (r['points'] as num).toInt(), rank: (r['rank'] as num).toInt()),
    total: (r['points'] as num).toInt(),
    isMe: me,
  );

  static String _period(Period p) => p.name;

  Future<LeaderboardData> _board(String fam, Period p, {String? groupId, String? myId, int limit = 50}) async {
    final d = (await _dio.get<Map<String, dynamic>>('${_g(fam)}/leaderboard', queryParameters: {'period': _period(p), 'limit': limit, 'groupId': ?groupId})).data!;
    final rows = [for (final r in (d['rows'] as List)) _row((r as Map).cast(), me: '${r['studentId']}' == myId)];
    final me = d['me'] is Map ? _row((d['me'] as Map).cast(), me: true) : null;
    return LeaderboardData(rows: rows, range: RankingEngine.range(p, _now()), me: me);
  }

  Future<LeaderboardData> _competitionBoard(String fam, String competitionId, String? myId, Period p) async {
    Map<String, dynamic> d;
    if (fam.isEmpty) {
      d = (await _dio.get<Map<String, dynamic>>('$_global/cross-family-competitions/$competitionId/board', queryParameters: {'limit': 50})).data!;
    } else {
      try {
        d = (await _dio.get<Map<String, dynamic>>('${_g(fam)}/competitions/$competitionId/board', queryParameters: {'limit': 50})).data!;
      } on DioException catch (e) {
        if (e.response?.statusCode != 404) rethrow;
        d = (await _dio.get<Map<String, dynamic>>('$_global/cross-family-competitions/$competitionId/board', queryParameters: {'limit': 50})).data!;
      }
    }
    final rows = [for (final r in (d['rows'] as List)) _row((r as Map).cast(), me: '${r['studentId']}' == myId)];
    final me = d['me'] is Map ? _row((d['me'] as Map).cast(), me: true) : null;
    return LeaderboardData(rows: rows, range: RankingEngine.range(p, _now()), me: me);
  }

  Future<Map<String, String>> _categoryNames(String fam) async {
    final d = (await _dio.get<List<dynamic>>('${_g(fam)}/categories')).data!;
    return {for (final c in d) '${(c as Map)['id']}': '${c['nameAr']}'};
  }

  String _fam(AppUser u) => u.familyId ?? '';

  // --------------------------------------------------------------- student
  @override
  Future<Result<StudentOverview>> overview(AppUser student) => _run(() async {
    final fam = _fam(student);
    final o = (await _dio.get<Map<String, dynamic>>('${_g(fam)}/me/overview')).data!;
    final cats = await _categoryNames(fam);
    final challenges = [for (final c in await _all('${_g(fam)}/challenges')) viewFrom(c, categories: cats)];
    final active = challenges.where((c) => c.status.isOpen).toList();
    final comps = [for (final c in _mergeRows(await _all('${_g(fam)}/competitions'), await _crossAll())) _comp(c)];
    final family = await _board(fam, Period.month, myId: student.id, limit: 5);
    final group = student.classId == null ? null : await _board(fam, Period.month, groupId: student.classId, myId: student.id, limit: 5);
    final recent = <(StudentAchievement, Achievement)>[
      for (final a in (o['recentAchievements'] as List? ?? const []))
        (
          StudentAchievement(id: '${(a as Map)['id']}', familyId: fam, studentId: student.id, achievementId: '${a['id']}', at: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true)),
          achievementFrom(a.cast(), fam),
        ),
    ];
    return StudentOverview(
      config: FamilyGamiConfig(familyId: fam),
      activeChallenges: active,
      myCompetitions: comps.where((c) => c.status.visibleToStudents).toList(),
      weekPoints: (o['weekPoints'] as num).toInt(),
      monthPoints: (o['monthPoints'] as num).toInt(),
      totalPoints: (o['totalPoints'] as num).toInt(),
      familyRank: (o['familyRank'] as num?)?.toInt(),
      groupRank: (o['groupRank'] as num?)?.toInt(),
      recentAchievements: recent,
      deadlines: ([...active]..sort((a, b) => a.challenge.end.compareTo(b.challenge.end))).take(5).toList(),
      familyTop: family.rows,
      groupTop: group?.rows ?? const [],
    );
  });

  @override
  Future<Result<List<ChallengeView>>> myChallenges(AppUser student) => _run(() async {
    final cats = await _categoryNames(_fam(student));
    return [for (final c in await _all('${_g(_fam(student))}/challenges')) viewFrom(c, categories: cats)];
  });

  @override
  Future<Result<ChallengeView>> challengeFor(AppUser student, String challengeId) => _run(() async {
    final cats = await _categoryNames(_fam(student));
    final row = (await _all('${_g(_fam(student))}/challenges')).where((c) => '${c['id']}' == challengeId).firstOrNull;
    if (row == null) throw const _Fail(NotFoundFailure('challenge'));
    return viewFrom(row, categories: cats);
  });

  /// Nothing to join on the server: open challenges accept a submission directly.
  @override
  Future<Result<ChallengeView>> join(AppUser student, String challengeId) => challengeFor(student, challengeId);

  @override
  Future<Result<ChallengeView>> submit(AppUser student, String challengeId, {String note = '', String noteEn = '', List<String> evidence = const []}) async {
    final r = await _run(() async {
      await _dio.post<void>('${_g(_fam(student))}/challenges/$challengeId/submissions', data: {'text': note.isEmpty ? null : note, 'textEn': noteEn.isEmpty ? null : noteEn, 'mediaUrl': evidence.isEmpty ? null : evidence.first});
    });
    if (r.isErr) return Result.err(r.failureOrNull!);
    _touch();
    return challengeFor(student, challengeId);
  }

  @override
  Future<Result<ChallengeView>> cancelParticipation(AppUser student, String challengeId) async {
    final r = await _run(() async {
      final rows = await _all('${_g(_fam(student))}/submissions', query: {'challengeId': challengeId, 'status': 'pending'});
      if (rows.isEmpty) throw const _Fail(NotFoundFailure('submission'));
      await _dio.post<void>('${_g(_fam(student))}/submissions/${rows.first['id']}/cancel');
    });
    if (r.isErr) return Result.err(r.failureOrNull!);
    _touch();
    return challengeFor(student, challengeId);
  }

  @override
  Future<Result<List<Competition>>> myCompetitions(AppUser student) => _run(() async {
        final fam = _fam(student);
        return [for (final c in _mergeRows(await _all('${_g(fam)}/competitions'), await _crossAll())) _comp(c)];
      });

  @override
  Future<Result<Competition>> joinCompetition(AppUser student, String competitionId) => _run(() async {
        final fam = _fam(student);
        Future<Map<String, dynamic>?> findInFamily() async => (await _all('${_g(fam)}/competitions')).where((c) => '${c['id']}' == competitionId).firstOrNull;
        final row = await findInFamily();
        if (row != null) {
          final comp = _comp(row);
          // Cross-family competitions are joined through the global route when
          // the caller does not see them in the family list, but joining via
          // either route is equivalent for a participating student.
          await _dio.post<void>(comp.isCross ? '$_global/cross-family-competitions/$competitionId/join' : '${_g(fam)}/competitions/$competitionId/join');
          _touch();
          final fresh = await findInFamily();
          return fresh == null ? comp : _comp(fresh);
        }
        // Not listed for the caller's family: try the global cross-family route.
        await _dio.post<void>('$_global/cross-family-competitions/$competitionId/join');
        _touch();
        final fresh = await findInFamily();
        if (fresh != null) return _comp(fresh);
        final g = (await _crossAll()).where((c) => '${c['id']}' == competitionId).firstOrNull;
        if (g != null) return _comp(g);
        throw const _Fail(NotFoundFailure('competition'));
      });

  /// Auto-enrolling competitions count every visible one; the others only those the student joined.
  @override
  Future<Result<Set<String>>> joinedCompetitionIds(AppUser student) => _run(() async {
        final rows = _mergeRows(await _all('${_g(_fam(student))}/competitions'), await _crossAll());
        final out = <String>{};
        for (final c in rows) {
          final comp = _comp(c);
          if (c['joined'] == true || comp.autoEnroll) out.add(comp.id);
        }
        return out;
      });

  @override
  Future<Result<LeaderboardData>> studentBoard(AppUser student, {required bool family, required Period period, String? competitionId}) async {
    if (competitionId != null) return _run(() => _competitionBoard(_fam(student), competitionId, student.id, period));
    if (!family && student.classId == null) return const Result.err(NotFoundFailure('group'));
    return _run(() => _board(_fam(student), period, groupId: family ? null : student.classId, myId: student.id));
  }

  @override
  Future<Result<List<(StudentAchievement, Achievement)>>> achievementsOf(AppUser viewer, String studentId) => _run(() async {
    final fam = _fam(viewer);
    final d = (await _dio.get<List<dynamic>>('${_g(fam)}/students/$studentId/achievements')).data!;
    return [
      for (final a in d)
        (StudentAchievement(id: '${(a as Map)['id']}', familyId: fam, studentId: studentId, achievementId: '${a['id']}', at: _dt(a['earnedAt'])), achievementFrom(a.cast(), fam)),
    ];
  });

  // --------------------------------------------------------------- manager
  @override
  Future<Result<FamilyGamiConfig>> config(AppUser actor, String familyId) => _run(() async {
    final d = (await _dio.get<List<dynamic>>('${_g(familyId)}/categories')).data!;
    final k = (await _dio.get<Map<String, dynamic>>('${_g(familyId)}/config')).data!;
    return FamilyGamiConfig(
      familyId: familyId,
      enabled: k['enabled'] != false,
      weekStartDay: (k['weekStartDay'] as num?)?.toInt() ?? DateTime.saturday,
      allowResubmit: k['allowResubmit'] == true,
      servantMaxPoints: (k['servantMaxPoints'] as num?)?.toInt() ?? 0,
      shopMapping: k['shopMapping'] == true,
      shopRatio: (k['shopRatio'] as num?)?.toInt() ?? 1,
      reminderHours: (k['reminderHours'] as num?)?.toInt() ?? 24,
      categories: [for (final c in d) GamiCategory(id: '${(c as Map)['id']}', nameAr: '${c['nameAr']}', nameEn: '${c['nameEn']}', icon: '${c['icon'] ?? 'star'}')],
    );
  });

  @override
  Future<Result<void>> saveConfig(AppUser actor, FamilyGamiConfig c) => _run(() async {
    await _dio.put<void>('${_g(c.familyId)}/config', data: {
      'enabled': c.enabled,
      'weekStartDay': c.weekStartDay,
      'allowResubmit': c.allowResubmit,
      'servantMaxPoints': c.servantMaxPoints,
      'shopMapping': c.shopMapping,
      'shopRatio': c.shopRatio,
      'reminderHours': c.reminderHours,
    });
    _touch();
  });

  @override
  Future<Result<ManagerScope>> scope(AppUser actor, String familyId) => _run(() async {
    final stages = {for (final s in ((await _dio.get<List<dynamic>>('families/$familyId/stages')).data!)) '${(s as Map)['id']}': '${s['name']}'};
    final groups = [
      for (final g in await _all('families/$familyId/groups')) GroupLite(id: '${g['id']}', name: '${g['name']}', stageId: '${g['stageId']}', stageName: stages['${g['stageId']}'] ?? '', studentCount: (g['studentCount'] as num?)?.toInt() ?? 0),
    ];
    return ManagerScope(wholeFamily: actor.role == UserRole.admin || actor.role == UserRole.secretary, groups: groups, allGroups: groups);
  });

  @override
  Future<Result<List<Competition>>> competitions(AppUser actor, String familyId) => _run(() async {
        final rows = _mergeRows(await _all('${_g(familyId)}/competitions'), await _crossAll());
        return [for (final c in rows) _comp(c)];
      });

  @override
  Future<Result<Competition>> saveCompetition(AppUser actor, Competition c) async {
    final cross = c.scope == CompScope.crossFamily || c.familyIds.length > 1;
    return _run(() async {
      final multi = !cross && (c.scope == CompScope.groups || c.groupIds.length > 1);
      final singleGroup = !cross && !multi && c.groupIds.isNotEmpty ? c.groupIds.first : null;
      final body = {
        'title': c.titleAr.isNotEmpty ? c.titleAr : c.titleEn,
        'description': c.descAr.isNotEmpty ? c.descAr : c.descEn,
        'startsAt': c.start.toUtc().toIso8601String(),
        'endsAt': c.end.toUtc().toIso8601String(),
        'scope': cross ? 'crossFamily' : (multi ? 'groups' : (singleGroup == null ? 'family' : 'group')),
        if (cross) 'familyIds': c.familyIds,
        if (!cross) 'groupId': singleGroup,
        if (multi) 'groupIds': c.groupIds,
        'winnerPoints': c.prizePoints.isEmpty ? 0 : c.prizePoints.first,
        'extra': {
          'titleEn': c.titleEn,
          'descEn': c.descEn,
          'cover': c.cover,
          'stageIds': cross ? const <String>[] : c.stageIds,
          'managerIds': c.managerIds,
          'scoring': c.scoring.name,
          'autoEnroll': c.autoEnroll,
          'showLeaderboard': c.showLeaderboard,
          'prizePoints': c.prizePoints,
          if (!cross) 'achievementId': c.achievementId,
          'milestones': c.milestones,
        },
      };
      final res = cross
          ? (c.id.isEmpty
              ? await _dio.post<Map<String, dynamic>>('$_global/cross-family-competitions', data: body)
              : await _dio.put<Map<String, dynamic>>('$_global/cross-family-competitions/${c.id}', data: body))
          : (c.id.isEmpty
              ? await _dio.post<Map<String, dynamic>>('${_g(c.familyId)}/competitions', data: body)
              : await _dio.put<Map<String, dynamic>>('${_g(c.familyId)}/competitions/${c.id}', data: body));
      _touch();
      final saved = _comp(res.data!);
      if (cross) _crossIds.add(saved.id);
      return saved;
    });
  }

  /// Runs a competition status operation through the family route, falling
  /// back to the global cross-family route for competitions of other families.
  Future<void> _competitionAction(AppUser actor, String id, String op) async {
    final fam = actor.familyId ?? '';
    if (_crossIds.contains(id) && fam.isEmpty) {
      await _dio.post<void>('$_global/cross-family-competitions/$id/$op');
      return;
    }
    try {
      await _dio.post<void>('${_g(fam)}/competitions/$id/$op');
    } on DioException catch (e) {
      if (e.response?.statusCode != 404) rethrow;
      await _dio.post<void>('$_global/cross-family-competitions/$id/$op');
    }
  }

  @override
  Future<Result<void>> setCompetitionStatus(AppUser actor, String id, GStatus status) async {
    final op = switch (status) {
      GStatus.active => 'publish',
      GStatus.completed || GStatus.expired => 'end',
      GStatus.cancelled => 'cancel',
      GStatus.paused => 'pause',
      GStatus.archived => 'archive',
      GStatus.draft => 'draft',
      GStatus.scheduled => 'publish',
    };
    return _run(() async {
      await _competitionAction(actor, id, op);
      _touch();
    });
  }

  @override
  Future<Result<void>> deleteCompetition(AppUser actor, String id) => _run(() async {
        final fam = actor.familyId ?? '';
        if (_crossIds.contains(id) && fam.isEmpty) {
          await _dio.delete<void>('$_global/cross-family-competitions/$id');
        } else {
          try {
            await _dio.delete<void>('${_g(fam)}/competitions/$id');
          } on DioException catch (e) {
            if (e.response?.statusCode != 404) rethrow;
            await _dio.delete<void>('$_global/cross-family-competitions/$id');
          }
        }
        _touch();
      });

  @override
  Future<Result<int>> publishResults(AppUser actor, String competitionId) => _run(() async {
        final fam = actor.familyId ?? '';
        Map<String, dynamic> d;
        if (_crossIds.contains(competitionId) && fam.isEmpty) {
          d = (await _dio.post<Map<String, dynamic>>('$_global/cross-family-competitions/$competitionId/publish-results')).data!;
        } else {
          try {
            d = (await _dio.post<Map<String, dynamic>>('${_g(fam)}/competitions/$competitionId/publish-results')).data!;
          } on DioException catch (e) {
            if (e.response?.statusCode != 404) rethrow;
            d = (await _dio.post<Map<String, dynamic>>('$_global/cross-family-competitions/$competitionId/publish-results')).data!;
          }
        }
        _touch();
        return (d['awarded'] as num).toInt();
      });

  @override
  Future<Result<List<Challenge>>> challenges(AppUser actor, String familyId) => _run(() async => [for (final c in await _all('${_g(familyId)}/challenges')) challengeFrom(c)]);

  @override
  Future<Result<Challenge>> saveChallenge(AppUser actor, Challenge c) async {
    return _run(() async {
      final body = {
        'title': c.titleAr.isNotEmpty ? c.titleAr : c.titleEn,
        'description': c.descAr.isNotEmpty ? c.descAr : c.descEn,
        'points': c.points,
        'startsAt': c.start.toUtc().toIso8601String(),
        'endsAt': c.end.toUtc().toIso8601String(),
        'requiresReview': c.approvalRequired,
        'groupId': c.groupIds.length == 1 && c.studentIds.isEmpty ? c.groupIds.first : null,
        if (c.groupIds.length > 1 || c.studentIds.isNotEmpty) 'groupIds': c.groupIds,
        if (c.studentIds.isNotEmpty) 'studentIds': c.studentIds,
        'categoryId': c.categoryId.isEmpty ? null : c.categoryId,
        'competitionId': c.competitionId,
        'extra': {
          'titleEn': c.titleEn,
          'descEn': c.descEn,
          'cover': c.cover,
          'requirementsAr': c.requirementsAr,
          'requirementsEn': c.requirementsEn,
          'evidence': c.evidence.name,
          'shopPoints': c.shopPoints,
          'achievementId': c.achievementId,
          'maxParticipants': c.maxParticipants,
          'allowResubmit': c.allowResubmit,
        },
      };
      final res = c.id.isEmpty ? await _dio.post<Map<String, dynamic>>('${_g(c.familyId)}/challenges', data: body) : await _dio.put<Map<String, dynamic>>('${_g(c.familyId)}/challenges/${c.id}', data: body);
      _touch();
      return challengeFrom(res.data!);
    });
  }

  @override
  Future<Result<void>> setChallengeStatus(AppUser actor, String id, GStatus status) async {
    final op = switch (status) {
      GStatus.active || GStatus.scheduled => 'publish',
      GStatus.completed || GStatus.expired => 'end',
      GStatus.cancelled => 'cancel',
      GStatus.paused => 'pause',
      GStatus.archived => 'archive',
      GStatus.draft => 'draft',
    };
    return _run(() async {
      await _dio.post<void>('${_g(actor.familyId ?? '')}/challenges/$id/$op');
      _touch();
    });
  }

  @override
  Future<Result<void>> deleteChallenge(AppUser actor, String id) => _run(() async {
    await _dio.delete<void>('${_g(actor.familyId ?? '')}/challenges/$id');
    _touch();
  });

  @override
  Future<Result<List<SubmissionView>>> submissions(AppUser actor, String familyId) => _run(() async {
    final rows = await _all('${_g(familyId)}/submissions');
    return [
      for (final r in rows)
        SubmissionView(
          submission: ChallengeSubmission(
            id: '${r['id']}',
            familyId: familyId,
            challengeId: '${r['challengeId']}',
            studentId: '${r['studentId']}',
            note: '${r['text'] ?? ''}',
            noteEn: '${r['textEn'] ?? ''}',
            evidence: [if ((r['mediaUrl'] as String?)?.isNotEmpty ?? false) r['mediaUrl'] as String],
            status: _subStatus(r['status'] as String?),
            submittedAt: _dt(r['createdAt']),
          ),
          challenge: Challenge(id: '${r['challengeId']}', familyId: familyId, titleAr: '${r['challengeTitle']}', start: _dt(r['createdAt']), end: _dt(r['createdAt']), points: (r['points'] as num?)?.toInt() ?? 0, createdAt: _dt(r['createdAt'])),
          student: PersonLite(id: '${r['studentId']}', name: '${r['studentName']}'),
        ),
    ];
  });

  @override
  Future<Result<void>> review(AppUser actor, String submissionId, {required bool approve, String reason = ''}) => _run(() async {
    await _dio.post<void>('${_g(actor.familyId ?? '')}/submissions/$submissionId/review', data: {'approve': approve, if (reason.isNotEmpty) 'note': reason});
    _touch();
  });

  @override
  Future<Result<List<Achievement>>> achievementDefs(AppUser actor, String familyId) => _run(() async {
    final d = (await _dio.get<List<dynamic>>('${_g(familyId)}/achievements')).data!;
    return [for (final a in d) achievementFrom((a as Map).cast(), familyId)];
  });

  @override
  Future<Result<void>> saveAchievement(AppUser actor, Achievement a) async {
    if (a.id.isNotEmpty) {
      return _run(() async {
        // the threshold is not part of the app model: the server keeps it when omitted
        await _dio.put<void>('${_g(a.familyId)}/achievements/${a.id}', data: {'titleAr': a.nameAr, 'titleEn': a.nameEn.isEmpty ? a.nameAr : a.nameEn, 'icon': a.icon});
        _touch();
      });
    }
    return _run(() async {
      await _dio.post<void>('${_g(a.familyId)}/achievements', data: {'titleAr': a.nameAr, 'titleEn': a.nameEn.isEmpty ? a.nameAr : a.nameEn, 'icon': a.icon, 'pointsThreshold': 0});
      _touch();
    });
  }

  @override
  Future<Result<void>> grantAchievement(AppUser actor, String familyId, String studentId, String achievementId) => _run<void>(() async {
    await _dio.post<void>('${_g(familyId)}/achievements/$achievementId/grant/$studentId');
    _touch();
  });

  @override
  Future<Result<Map<String, int>>> achievementCounts(AppUser actor, String familyId) => _run(() async {
    final d = (await _dio.get<Map<String, dynamic>>('${_g(familyId)}/achievements/counts')).data!;
    return {for (final e in d.entries) e.key: (e.value as num).toInt()};
  });

  @override
  Future<Result<LeaderboardData>> board(AppUser actor, String familyId, {String? groupId, required Period period, String? competitionId}) async {
    if (competitionId != null) return _run(() => _competitionBoard(familyId, competitionId, actor.id, period));
    return _run(() => _board(familyId, period, groupId: groupId, myId: actor.id));
  }

  @override
  Future<Result<LeaderboardData>> globalBoard(AppUser actor, {required Period period}) => _run(() async {
    final d = (await _dio.get<Map<String, dynamic>>('gamification/leaderboard', queryParameters: {'period': _period(period), 'limit': 50})).data!;
    return LeaderboardData(rows: [for (final r in (d['rows'] as List)) _row((r as Map).cast())], range: RankingEngine.range(period, _now()));
  });

  @override
  Future<Result<List<PersonLite>>> students(AppUser actor, String familyId) => _run(() async {
    final rows = await _all('students', query: {'familyId': familyId});
    return [for (final r in rows) PersonLite(id: '${r['id']}', name: '${r['name']}', avatar: r['avatar'] as String?, groupName: '${r['className'] ?? ''}')];
  });

  Future<PointsTx> _award(AppUser actor, String familyId, String studentId, int amount, String reason, PointsKind kind) async {
    final r = (await _dio.post<Map<String, dynamic>>('${_g(familyId)}/points', data: {'studentId': studentId, 'amount': amount, 'reason': reason})).data!;
    _touch();
    return _tx(r, familyId, kind: kind, issuer: actor.id);
  }

  static PointsTx _tx(Map<String, dynamic> r, String fam, {PointsKind? kind, String issuer = 'system'}) => PointsTx(
    id: '${r['id']}',
    familyId: fam,
    studentId: '${r['studentId']}',
    amount: (r['amount'] as num).toInt(),
    reason: '${r['reason'] ?? ''}',
    kind: kind ?? switch ('${r['sourceType']}') {
      'challenge' => PointsKind.challenge,
      'competition' => PointsKind.competition,
      'achievement' => PointsKind.achievement,
      'reversal' => PointsKind.reversal,
      _ => PointsKind.manual,
    },
    issuerId: issuer,
    at: _dt(r['createdAt']),
  );

  @override
  Future<Result<PointsTx>> distribute(AppUser actor, String familyId, String studentId, int amount, String reason) =>
      amount <= 0 ? Future.value(const Result.err(ValidationFailure('gami.v.amount'))) : _run(() => _award(actor, familyId, studentId, amount, reason, PointsKind.manual));

  @override
  Future<Result<PointsTx>> adjust(AppUser actor, String familyId, String studentId, int amount, String reason) =>
      amount == 0 ? Future.value(const Result.err(ValidationFailure('gami.v.amount'))) : _run(() => _award(actor, familyId, studentId, amount, reason, PointsKind.manual));

  @override
  Future<Result<PointsTx>> reverse(AppUser actor, String txId, String reason) async {
    final fam = actor.familyId;
    if (fam == null || fam.isEmpty) return const Result.err(ValidationFailure('gami.v.family'));
    return _run(() async {
      final r = (await _dio.post<Map<String, dynamic>>('${_g(fam)}/points/$txId/reverse', data: {'reason': reason})).data!;
      _touch();
      return _tx(r, fam, issuer: actor.id);
    });
  }

  @override
  Future<Result<List<PointsTx>>> ledger(AppUser actor, String familyId) => _run(() async => [for (final r in await _all('${_g(familyId)}/points')) _tx(r, familyId)]);

  @override
  Future<Result<GamiStats>> stats(AppUser actor, String familyId) => _run(() async {
    final d = (await _dio.get<Map<String, dynamic>>('${_g(familyId)}/stats')).data!;
    int i(String k) => (d[k] as num).toInt();
    return GamiStats(
      competitions: i('competitions'),
      activeCompetitions: i('activeCompetitions'),
      challenges: i('challenges'),
      activeChallenges: i('activeChallenges'),
      participants: i('participants'),
      students: i('students'),
      pendingReviews: i('pendingReviews'),
      approved: i('approved'),
      rejected: i('rejected'),
      pointsAwarded: i('pointsAwarded'),
      achievementsGranted: i('achievementsGranted'),
      byCategory: {for (final e in ((d['byCategory'] as Map?) ?? const {}).entries) '${e.key}': (e.value as num).toInt()},
      topStudents: [for (final r in (d['topStudents'] as List? ?? const [])) _row((r as Map).cast())],
    );
  });

  @override
  Future<Result<List<GamiAudit>>> audit(AppUser actor, String familyId) => _run(() async => [
    for (final r in await _all('${_g(familyId)}/audit'))
      GamiAudit(id: '${r['id']}', at: _dt(r['at']), actorId: '${r['actorId']}', familyId: familyId, action: '${r['action']}', target: '${r['target']}', detail: '${r['detail']}'),
  ]);
}

class _Fail implements Exception {
  const _Fail(this.failure);
  final Failure failure;
}
