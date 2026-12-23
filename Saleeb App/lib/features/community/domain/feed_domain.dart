import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/performance/paging.dart';
import 'package:equatable/equatable.dart';
import 'package:saleeb_app/core/people/person_info.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

/// Reaction ids; the UI maps them to emoji.
/// Default ids; the live catalog is per family (`InteractionSettings.reactions`).
const reactionTypes = ['like', 'love', 'happy', 'laugh', 'sad', 'angry', 'pray', 'clap'];

class FeedPost extends Equatable {
  const FeedPost({
    required this.id,
    required this.author,
    required this.text,
    required this.createdAt,
    required this.media,
    required this.reactions,
    required this.myReaction,
    required this.commentCount,
    required this.pinned,
    required this.edited,
    required this.canEdit,
    required this.canDelete,
    this.classId,
    this.textEn = '',
  });

  final String id;
  final PersonInfo author;
  final String text;
  final DateTime createdAt;
  final List<String> media;
  final Map<String, int> reactions;
  final String? myReaction;
  final int commentCount;
  final bool pinned;
  final bool edited;
  final bool canEdit;
  final bool canDelete;
  final String? classId;

  /// Additive English copy; the UI falls back to [text] when empty.
  final String textEn;

  String get displayText => localizedText(text, textEn);

  int get totalReactions => reactions.values.fold(0, (a, b) => a + b);

  @override
  List<Object?> get props => [
    id,
    text,
    reactions,
    myReaction,
    commentCount,
    edited,
    pinned,
  ];
}

class FeedComment extends Equatable {
  const FeedComment({
    required this.id,
    required this.author,
    required this.text,
    required this.createdAt,
    required this.parentId,
    required this.likes,
    required this.liked,
    required this.canDelete,
    this.textEn,
    this.predefined = false,
  });

  final String id;
  final PersonInfo author;
  final String text;

  /// English snapshot of a predefined (student) comment; `text` is Arabic then.
  final String? textEn;

  String get displayText => localizedText(text, textEn ?? '');

  /// `true` for a comment published from a configured template.
  final bool predefined;
  final DateTime createdAt;
  final String? parentId;
  final int likes;
  final bool liked;
  final bool canDelete;

  @override
  List<Object?> get props => [id, text, likes, liked];
}

class PostThread extends Equatable {
  const PostThread({required this.post, required this.comments});

  final FeedPost post;
  final List<FeedComment> comments;

  @override
  List<Object?> get props => [post, comments];
}

class ContentReport extends Equatable {
  const ContentReport({
    required this.id,
    required this.targetType,
    required this.targetId,
    required this.reason,
    required this.reporter,
    required this.excerpt,
    required this.resolved,
    this.reasonEn = '',
  });

  final String id;
  final String targetType;
  final String targetId;
  final String reason;

  /// Additive English copy of [reason].
  final String reasonEn;
  final PersonInfo reporter;
  final String excerpt;
  final bool resolved;

  String displayReason(bool ar) {
    final primary = ar ? reason : reasonEn;
    final fallback = ar ? reasonEn : reason;
    return primary.trim().isNotEmpty ? primary : fallback;
  }

  @override
  List<Object?> get props => [id, resolved];
}

abstract interface class FeedRepository {
  Future<Result<List<FeedPost>>> getFeed(AppUser viewer);

  /// One page of the feed, newest first. Production contract:
  /// `GET /feed?limit=20&cursor=<opaque>` -> `{items, nextCursor, hasMore}` with
  /// blocking/visibility applied by the server. The mock slices [getFeed].
  Future<Result<PageResult<FeedPost>>> getFeedPage(AppUser viewer, PageRequest request);

  Future<Result<PostThread>> getThread(AppUser viewer, String postId);

  Future<Result<void>> createPost(
    AppUser viewer, {
    required String text,
    List<String> media,
    String? textEn,
  });

  Future<Result<void>> editPost(AppUser viewer, String id, String text, {String? textEn});

  Future<Result<void>> deletePost(AppUser viewer, String id);

  /// [reaction] `null` removes the viewer's reaction; the same reaction again
  /// also removes it (toggle).
  Future<Result<void>> react(AppUser viewer, String postId, String? reaction);

  Future<Result<void>> addComment(
    AppUser viewer,
    String targetType,
    String targetId,
    String text, {
    String? parentId,
    String? textEn,
  });

  Future<Result<void>> likeComment(AppUser viewer, String commentId);

  Future<Result<void>> deleteComment(AppUser viewer, String commentId);

  Future<Result<List<FeedComment>>> comments(
    AppUser viewer,
    String targetType,
    String targetId,
  );

  Future<Result<void>> report(
    AppUser viewer,
    String targetType,
    String targetId,
    String reason, {
    String? reasonEn,
  });

  Future<Result<void>> blockUser(AppUser viewer, String userId);

  Future<Result<List<ContentReport>>> reports(AppUser viewer);

  Future<Result<void>> resolveReport(
    AppUser viewer,
    String reportId, {
    required bool removeContent,
  });
}
