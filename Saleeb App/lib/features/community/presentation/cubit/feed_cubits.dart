import 'package:saleeb_app/core/async/paged_async_cubit.dart';
import 'package:saleeb_app/core/performance/paging.dart';
import 'package:saleeb_app/core/async/async_state.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/community/domain/feed_domain.dart';

class FeedCubit extends PagedAsyncCubit<FeedPost> {
  FeedCubit({required this.viewer, required this.repo});

  final AppUser viewer;
  final FeedRepository repo;

  @override
  Future<Result<PageResult<FeedPost>>> fetchPage(PageRequest request) => repo.getFeedPage(viewer, request);

  @override
  String idOf(FeedPost item) => item.id;

  Future<Failure?> create(String text, List<String> media, {String? textEn}) =>
      mutate(() => repo.createPost(viewer, text: text, media: media, textEn: textEn));

  Future<Failure?> edit(String id, String text, {String? textEn}) =>
      mutate(() => repo.editPost(viewer, id, text, textEn: textEn));

  Future<Failure?> delete(String id) => mutate(() => repo.deletePost(viewer, id));

  Future<Failure?> react(String id, String? reaction) =>
      mutate(() => repo.react(viewer, id, reaction));

  Future<Failure?> report(String id, String reason, {String? reasonEn}) =>
      mutate(() => repo.report(viewer, 'post', id, reason, reasonEn: reasonEn));

  Future<Failure?> block(String userId) =>
      mutate(() => repo.blockUser(viewer, userId));
}

class ThreadCubit extends AsyncCubit<PostThread> {
  ThreadCubit({required this.viewer, required this.repo, required this.postId});

  final AppUser viewer;
  final FeedRepository repo;
  final String postId;

  @override
  Future<Result<PostThread>> fetch() => repo.getThread(viewer, postId);

  Future<Failure?> comment(String text, {String? parentId, String? textEn}) => mutate(
    () => repo.addComment(viewer, 'post', postId, text, parentId: parentId, textEn: textEn),
  );

  Future<Failure?> likeComment(String id) =>
      mutate(() => repo.likeComment(viewer, id));

  Future<Failure?> deleteComment(String id) =>
      mutate(() => repo.deleteComment(viewer, id));

  Future<Failure?> react(String? reaction) =>
      mutate(() => repo.react(viewer, postId, reaction));

  Future<Failure?> reportComment(String id, String reason, {String? reasonEn}) =>
      mutate(() => repo.report(viewer, 'comment', id, reason, reasonEn: reasonEn));

  Future<Failure?> reportPost(String reason, {String? reasonEn}) =>
      mutate(() => repo.report(viewer, 'post', postId, reason, reasonEn: reasonEn));
}

class ReportsCubit extends AsyncCubit<List<ContentReport>> {
  ReportsCubit({required this.viewer, required this.repo});

  final AppUser viewer;
  final FeedRepository repo;

  @override
  Future<Result<List<ContentReport>>> fetch() => repo.reports(viewer);

  Future<Failure?> resolve(String id, {required bool remove}) =>
      mutate(() => repo.resolveReport(viewer, id, removeContent: remove));
}
