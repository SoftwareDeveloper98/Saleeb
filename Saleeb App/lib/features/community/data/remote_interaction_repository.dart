import 'dart:async';

import 'package:dio/dio.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/performance/paging.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/community/domain/interaction_core.dart';
import 'package:saleeb_app/features/community/domain/interaction_repository.dart';
import 'package:saleeb_app/features/my_account/domain/my_account_core.dart' show PublishAuditEntry;

/// Reactions, saves, predefined comments, interaction settings and student
/// publishing against `api/v1/families/{f}/community/*`.
///
/// Reels are not on the API yet (their module comes with the reels repository),
/// so the server answers 404 for `reel` ids and that surfaces as a normal
/// failure; nothing is faked.
class RemoteInteractionRepository implements InteractionRepository {
  RemoteInteractionRepository(this._dio, this._familyId);

  final Dio _dio;
  final String? Function() _familyId;
  final Map<String, ({Future<Result<InteractionSettings>> future, DateTime expires})> _settingsReads = {};

  Future<Result<T>> _run<T>(Future<T> Function() body) async {
    try {
      return Result.ok(await body());
    } on _Local catch (e) {
      return Result.err(e.failure);
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }

  String _c(String familyId) => 'families/$familyId/community';
  String? _fam(AppUser u) => u.familyId ?? _familyId();

  Future<List<Map<String, dynamic>>> _pages(String path, {Map<String, dynamic>? query}) async {
    final out = <Map<String, dynamic>>[];
    for (var page = 1; page <= 100; page++) {
      final d = (await _dio.get<Map<String, dynamic>>(path, queryParameters: {...?query, 'page': page, 'pageSize': 100})).data!;
      out.addAll([for (final e in (d['items'] as List? ?? const [])) (e as Map).cast<String, dynamic>()]);
      if (d['hasNext'] != true) break;
    }
    return out;
  }

  @override
  Future<List<({String id, String name})>> managedFamilies(AppUser actor) async {
    try {
      return [for (final f in await _pages('families')) (id: '${f['id']}', name: '${f['name']}')];
    } on Object {
      return const [];
    }
  }

  /// Reads the student's own effective server grant; a hidden UI control is
  /// only a convenience and the create endpoint still enforces this policy.
  @override
  Future<bool> canPublish(AppUser viewer, ContentKind kind) async {
    if (viewer.role != UserRole.student) return true;
    final familyId = viewer.familyId;
    if (familyId == null || familyId.isEmpty) return false;
    try {
      final state = (await _dio.get<Map<String, dynamic>>('${_c(familyId)}/publish-self')).data;
      return state?[kind == ContentKind.reel ? 'reels' : 'community'] == true;
    } on Object {
      // Fail closed so loading/authorization/network failures never expose a
      // create affordance that the server will reject.
      return false;
    }
  }

  // ------------------------------------------------------------------ publishing
  @override
  Future<Result<List<PublishStudent>>> publishStudents(AppUser actor, String familyId) => _run(() async {
    final d = (await _dio.get<List<dynamic>>('${_c(familyId)}/publish-state')).data!;
    return [
      for (final e in d.cast<Map>())
        PublishStudent(
          id: '${e['studentId']}',
          name: '${e['name']}',
          community: e['community'] == true,
          reels: e['reels'] == true,
          profileContent: e['profileContent'] == true,
          explicit: e['explicit'] == true,
        ),
    ];
  });

  @override
  Future<Result<void>> setStudentPublishing(AppUser actor, {required String familyId, required String studentId, bool? community, bool? reels, bool? profileContent}) => _run<void>(() async {
    if (community == null && reels == null && profileContent == null) return;
    await _dio.put<void>('${_c(familyId)}/publish-state/$studentId', data: {'community': community, 'reels': reels, 'profileContent': profileContent});
  });

  @override
  Future<Result<void>> setFamilyPublishingDefault(AppUser actor, {required String familyId, bool? community, bool? reels, bool? profileContent}) => _run<void>(() async {
    if (community == null && reels == null && profileContent == null) return;
    await _dio.put<void>('${_c(familyId)}/publish-default', data: {'community': community, 'reels': reels, 'profileContent': profileContent});
  });

  @override
  Future<Result<List<PublishAuditEntry>>> publishingAudit(AppUser actor, String familyId) => _run(() async {
    final d = (await _dio.get<List<dynamic>>('${_c(familyId)}/publish-audit')).data!;
    return [for (final e in d) PublishAuditEntry.fromJson((e as Map).cast<String, dynamic>())];
  });

  @override
  Future<Result<StudentPublishGrant?>> familyPublishingDefault(AppUser actor, String familyId) => _run<StudentPublishGrant?>(() async {
    final d = (await _dio.get<Map<String, dynamic>>('${_c(familyId)}/publish-default')).data!;
    return StudentPublishGrant(id: '', familyId: familyId, studentId: StudentPublishGrant.familyDefault, community: d['community'] == true, reels: d['reels'] == true, profileContent: d['profile'] == true);
  });

  // ------------------------------------------------------------------ settings + reactions
  @override
  Future<Result<InteractionSettings>> settings(AppUser viewer, {String? familyId}) {
    final fam = (familyId != null && familyId.isNotEmpty) ? familyId : _fam(viewer);
    if (fam == null) return Future.value(const Result.err(NotFoundFailure('family')));
    final cached = _settingsReads[fam];
    if (cached != null && cached.expires.isAfter(DateTime.now())) return cached.future;
    final future = _run(() async => InteractionSettings.fromJson((await _dio.get<Map<String, dynamic>>('${_c(fam)}/interaction/settings')).data!));
    _settingsReads[fam] = (future: future, expires: DateTime.now().add(const Duration(seconds: 5)));
    unawaited(future.then((result) {
      if (result.isErr && identical(_settingsReads[fam]?.future, future)) _settingsReads.remove(fam);
    }));
    return future;
  }

  @override
  Future<Result<void>> registerShare(AppUser viewer, ContentKind kind, String contentId) => _run<void>(() async {
    final familyId = _fam(viewer);
    if (familyId == null) throw const _Local(NotFoundFailure('family'));
    await _dio.post<void>('${_c(familyId)}/interaction/${kind.id}/$contentId/share');
  });

  @override
  Future<Result<void>> saveSettings(AppUser actor, InteractionSettings settings) async {
    final result = await _run<void>(() async {
      if (settings.reactions.where((r) => r.active).isEmpty) throw const _Local(ValidationFailure('comm.v.noReaction'));
      if (settings.reactions.any((r) => r.id.isEmpty || r.emoji.trim().isEmpty)) throw const _Local(ValidationFailure('comm.v.reaction'));
      await _dio.put<void>('${_c(settings.familyId)}/interaction/settings', data: settings.toJson());
    });
    _settingsReads.remove(settings.familyId);
    return result;
  }

  @override
  Future<Result<List<ReactionDef>>> reactionCatalog(AppUser viewer, ContentKind kind) async {
    final r = await settings(viewer);
    return r.isErr ? Result.err(r.failureOrNull!) : Result.ok(r.valueOrNull!.activeReactions);
  }

  @override
  Future<Result<void>> react(AppUser viewer, ContentKind kind, String contentId, String? reaction) {
    final fam = _fam(viewer);
    if (fam == null) return Future.value(const Result.err(NotFoundFailure('family')));
    return _run<void>(() async {
      final path = '${_c(fam)}/interaction/${kind.id}/$contentId/reaction';
      if (reaction == null) {
        await _dio.delete<void>(path);
      } else {
        await _dio.put<void>(path, data: {'reaction': reaction});
      }
    });
  }

  // ------------------------------------------------------------------ saved
  @override
  Future<Result<bool>> toggleSave(AppUser viewer, ContentKind kind, String contentId) {
    final fam = _fam(viewer);
    if (fam == null) return Future.value(const Result.err(NotFoundFailure('family')));
    return _run(() async => (await _dio.post<Map<String, dynamic>>('${_c(fam)}/interaction/${kind.id}/$contentId/save')).data!['saved'] == true);
  }

  @override
  Future<Result<List<SavedRef>>> saved(AppUser viewer, {ContentKind? kind}) {
    final fam = _fam(viewer);
    if (fam == null) return Future.value(const Result.err(NotFoundFailure('family')));
    return _run(() async {
      final d = (await _dio.get<List<dynamic>>('${_c(fam)}/interaction/saved', queryParameters: {if (kind != null) 'kind': kind.id})).data!;
      return [for (final e in d.cast<Map>()) SavedRef(kind: ContentKind.parse(e['kind']), contentId: '${e['contentId']}', savedAt: DateTime.tryParse('${e['savedAt']}')?.toUtc() ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true))];
    });
  }

  // ------------------------------------------------------------------ predefined comments (student side)
  static List<CategoryChoices> _choices(List<dynamic> d, String fam) => [
    for (final e in d.cast<Map>())
      CategoryChoices(
        CommentCategory.fromJson({...(e['category'] as Map).cast<String, dynamic>(), 'familyId': fam}),
        [for (final c in (e['comments'] as List).cast<Map>()) PredefinedComment.fromJson({...c.cast<String, dynamic>(), 'familyId': fam})],
      ),
  ];

  @override
  Future<Result<List<CategoryChoices>>> choices(AppUser viewer, ContentKind kind, String contentId) {
    final fam = _fam(viewer);
    if (fam == null) return Future.value(const Result.err(NotFoundFailure('family')));
    return _run(() async => _choices((await _dio.get<List<dynamic>>('${_c(fam)}/interaction/${kind.id}/$contentId/comment-choices')).data!, fam));
  }

  @override
  Future<Result<ContentComment>> submitPredefined(AppUser viewer, ContentKind kind, String contentId, String templateId, {String? mentionUserId}) {
    final fam = _fam(viewer);
    if (fam == null) return Future.value(const Result.err(NotFoundFailure('family')));
    return _run(() async => _comment((await _dio.post<Map<String, dynamic>>('${_c(fam)}/interaction/${kind.id}/$contentId/comments/predefined', data: {'templateId': templateId, if (mentionUserId != null) 'mentionUserId': mentionUserId})).data!, fam, kind));
  }

  ContentComment _comment(Map<String, dynamic> c, String familyId, ContentKind kind) => ContentComment(
    id: '${c['id']}',
    familyId: familyId,
    kind: kind,
    contentId: '${c['postId']}',
    userId: '${c['authorId']}',
    predefinedId: '${c['predefinedId'] ?? ''}',
    textAr: '${c['textAr'] ?? c['text']}',
    textEn: '${c['textEn'] ?? c['text']}',
    createdAt: DateTime.tryParse('${c['createdAt']}')?.toUtc() ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
  );

  @override
  Future<Result<PageResult<ContentComment>>> commentsPage(AppUser viewer, ContentKind kind, String contentId, PageRequest request) {
    final fam = _fam(viewer);
    if (fam == null) return Future.value(const Result.err(NotFoundFailure('family')));
    return _run(() async {
      final d = (await _dio.get<Map<String, dynamic>>('${_c(fam)}/posts/$contentId/comments', queryParameters: {'page': request.page, 'pageSize': request.size})).data!;
      return PageResult(
        [for (final c in (d['items'] as List).cast<Map>()) _comment(c.cast<String, dynamic>(), fam, kind)],
        hasMore: d['hasNext'] == true,
        total: (d['totalCount'] as num?)?.toInt(),
      );
    });
  }

  @override
  Future<int> commentCount(ContentKind kind, String contentId) async {
    final fam = _familyId();
    if (fam == null) return 0;
    try {
      final d = (await _dio.get<Map<String, dynamic>>('${_c(fam)}/posts/$contentId/comments', queryParameters: {'page': 1, 'pageSize': 1})).data!;
      return (d['totalCount'] as num?)?.toInt() ?? 0;
    } on Object {
      return 0;
    }
  }

  @override
  Future<Result<void>> removeComment(AppUser actor, String commentId) => _run<void>(() async {
    await _dio.delete<void>('community/comments/$commentId');
  });

  // ------------------------------------------------------------------ comment management
  @override
  Future<Result<List<CommentCategory>>> categories(AppUser actor, String familyId) => _run(() async {
    final d = (await _dio.get<List<dynamic>>('${_c(familyId)}/comment-categories')).data!;
    return [for (final e in d) CommentCategory.fromJson((e as Map).cast<String, dynamic>())];
  });

  @override
  Future<Result<List<PredefinedComment>>> templates(AppUser actor, String familyId) => _run(() async {
    final d = (await _dio.get<List<dynamic>>('${_c(familyId)}/comment-templates')).data!;
    return [for (final e in d) PredefinedComment.fromJson((e as Map).cast<String, dynamic>())];
  });

  @override
  Future<Result<void>> saveCategory(AppUser actor, CommentCategory c) => _run<void>(() async {
    final bad = c.validate();
    if (bad != null) throw _Local(ValidationFailure(bad));
    final body = {'nameAr': c.nameAr, 'nameEn': c.nameEn, 'emoji': c.emoji, 'isActive': c.active, 'availabilityScope': c.scope.name};
    if (c.id.isEmpty) {
      await _dio.post<void>('${_c(c.familyId)}/comment-categories', data: body);
    } else {
      await _dio.put<void>('${_c(c.familyId)}/comment-categories/${c.id}', data: body);
    }
  });

  @override
  Future<Result<void>> deleteCategory(AppUser actor, String familyId, String id) => _run<void>(() async {
    await _dio.delete<void>('${_c(familyId)}/comment-categories/$id');
  });

  @override
  Future<Result<void>> reorderCategories(AppUser actor, String familyId, List<String> ids) => _run<void>(() async {
    await _dio.put<void>('${_c(familyId)}/comment-categories/order', data: ids);
  });

  @override
  Future<Result<void>> saveTemplate(AppUser actor, PredefinedComment t) => _run<void>(() async {
    final bad = t.validate();
    if (bad != null) throw _Local(ValidationFailure(bad));
    final body = {'categoryId': t.categoryId, 'textAr': t.textAr, 'textEn': t.textEn, 'emoji': t.emoji, 'isActive': t.active};
    if (t.id.isEmpty) {
      await _dio.post<void>('${_c(t.familyId)}/comment-templates', data: body);
    } else {
      await _dio.put<void>('${_c(t.familyId)}/comment-templates/${t.id}', data: body);
    }
  });

  @override
  Future<Result<void>> deleteTemplate(AppUser actor, String familyId, String id) => _run<void>(() async {
    await _dio.delete<void>('${_c(familyId)}/comment-templates/$id');
  });

  @override
  Future<Result<void>> reorderTemplates(AppUser actor, String familyId, String categoryId, List<String> ids) => _run<void>(() async {
    await _dio.put<void>('${_c(familyId)}/comment-categories/$categoryId/templates/order', data: ids);
  });

  @override
  Future<Result<List<CategoryChoices>>> previewChoices(AppUser actor, String familyId, ContentKind kind) => _run(() async {
    return _choices((await _dio.get<List<dynamic>>('${_c(familyId)}/comment-preview', queryParameters: {'kind': kind.id})).data!, familyId);
  });
}

class _Local implements Exception {
  const _Local(this.failure);
  final Failure failure;
}
