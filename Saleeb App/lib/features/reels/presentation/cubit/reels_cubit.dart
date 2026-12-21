import 'package:saleeb_app/core/performance/paging.dart';
import 'package:saleeb_app/core/async/paged_async_cubit.dart';
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/reels/domain/reels_domain.dart';

class ReelsCubit extends PagedAsyncCubit<Reel> {
  ReelsCubit({required this.viewer, required this.repo, this.initialId}) : super(pageSize: 8);

  final AppUser viewer;
  final ReelsRepository repo;
  final String? initialId;

  @override
  Future<Result<PageResult<Reel>>> fetchPage(PageRequest request) {
    final anchor = initialId;
    if (anchor == null || request.cursor != null) return repo.feedPage(viewer, request);
    return repo.feedPage(viewer, request.copyWith(filters: {...request.filters, 'aroundId': anchor}));
  }

  @override
  String idOf(Reel item) => item.id;

  Future<Failure?> like(String id) => mutate(() => repo.toggleLike(viewer, id));

  Future<Failure?> react(String id, String? reaction) => mutate(() => repo.react(viewer, id, reaction));

  Future<Failure?> save(String id) => mutate(() => repo.toggleSave(viewer, id));

  Future<Failure?> share(String id) => mutate(() => repo.registerShare(viewer, id));
}

class UploadState extends Equatable {
  const UploadState({this.fraction = 0, this.uploading = false, this.done = false, this.failure});

  final double fraction;
  final bool uploading;
  final bool done;
  final Failure? failure;

  @override
  List<Object?> get props => [fraction, uploading, done, failure];
}

class UploadCubit extends Cubit<UploadState> {
  UploadCubit({required this.viewer, required this.repo}) : super(const UploadState());

  final AppUser viewer;
  final ReelsRepository repo;

  Future<void> start(String title, String description, String media) async {
    emit(const UploadState(uploading: true));
    try {
      await for (final p in repo.upload(viewer, title: title, description: description, media: media)) {
        if (isClosed) return;
        emit(UploadState(fraction: p.fraction, uploading: !p.done, done: p.done));
      }
    } on Failure catch (f) {
      if (!isClosed) emit(UploadState(failure: f));
    } on Object catch (e) {
      if (!isClosed) emit(UploadState(failure: UnexpectedFailure(e)));
    }
  }
}
