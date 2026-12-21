import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saleeb_app/core/async/async_state.dart';
import 'package:saleeb_app/core/async/paged_async_cubit.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/performance/paging.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/reels/domain/reels_domain.dart';
import 'package:saleeb_app/features/reels/presentation/cubit/reels_cubit.dart';

import '../helpers/fake_repositories.dart';
import '../helpers/test_harness.dart';

class _MockReelsRepository extends Mock implements ReelsRepository {}

Reel _reel(String id, {int likes = 1}) => Reel(
  id: id,
  badge: 'New',
  title: 'Reel $id',
  subtitle: 'Subtitle',
  videoUrl: '/media/reels/$id.mp4',
  durationSeconds: 15,
  likes: likes,
  liked: false,
  saved: false,
  shares: 0,
);

void main() {
  late _MockReelsRepository repo;

  setUpAll(() => registerFallbackValue(const PageRequest()));

  setUp(() {
    repo = _MockReelsRepository();
  });

  group('ReelsCubit', () {
    ReelsCubit build() => ReelsCubit(viewer: studentUser, repo: repo);

    test('starts in the initial state with a page size of 8', () {
      final cubit = build();
      addTearDown(cubit.close);
      expect(cubit.pageSize, 8);
      expect(cubit.state.status, LoadStatus.initial);
      expect(cubit.state.data, isNull);
      expect(cubit.more.value, MoreStatus.idle);
    });

    test('load requests the first page and dedupes items by id', () async {
      final requests = <PageRequest>[];
      when(() => repo.feedPage(studentUser, any())).thenAnswer((inv) async {
        requests.add(inv.positionalArguments[1] as PageRequest);
        return Ok(
          PageResult(
            [_reel('r-1'), _reel('r-2'), _reel('r-1')],
            nextCursor: 'c-1',
            hasMore: true,
            total: 5,
          ),
        );
      });
      final cubit = build();
      addTearDown(cubit.close);

      await cubit.load();

      expect(requests.single.size, 8);
      expect(requests.single.cursor, isNull);
      expect(cubit.state.status, LoadStatus.success);
      expect(cubit.state.data!.map((r) => r.id), ['r-1', 'r-2']);
      expect(cubit.hasMore, isTrue);
      expect(cubit.total, 5);
      expect(cubit.more.value, MoreStatus.idle);
    });

    test('deep-link anchor applies only to the first page, not subsequent cursor pages', () async {
      final requests = <PageRequest>[];
      when(() => repo.feedPage(studentUser, any())).thenAnswer((inv) async {
        final request = inv.positionalArguments[1] as PageRequest;
        requests.add(request);
        return Ok(PageResult([_reel('r-${requests.length}')], nextCursor: requests.length == 1 ? '9' : null, hasMore: requests.length == 1));
      });
      final cubit = ReelsCubit(viewer: studentUser, repo: repo, initialId: 'shared-id');
      addTearDown(cubit.close);

      await cubit.load();
      await cubit.loadMore();

      expect(requests.first.filters['aroundId'], 'shared-id');
      expect(requests.last.filters, isEmpty);
      expect(requests.last.cursor, '9');
    });

    test('load failure reports the failure and no data', () async {
      when(() => repo.feedPage(studentUser, any())).thenAnswer(
        (_) async => const Result<PageResult<Reel>>.err(NetworkFailure()),
      );
      final cubit = build();
      addTearDown(cubit.close);

      await cubit.load();

      expect(cubit.state.status, LoadStatus.failure);
      expect(cubit.state.failure, const NetworkFailure());
      expect(cubit.state.data, isNull);
    });

    test('loadMore appends the next cursor page and drops duplicates', () async {
      final requests = <PageRequest>[];
      when(() => repo.feedPage(studentUser, any())).thenAnswer((inv) async {
        final request = inv.positionalArguments[1] as PageRequest;
        requests.add(request);
        return Ok(
          request.cursor == null
              ? PageResult(
                  [_reel('r-1'), _reel('r-2')],
                  nextCursor: 'c-1',
                  hasMore: true,
                  total: 3,
                )
              : PageResult(
                  [_reel('r-2'), _reel('r-3')],
                  hasMore: false,
                  total: 3,
                ),
        );
      });
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();

      await cubit.loadMore();

      expect(requests.map((r) => r.size), [8, 8]);
      expect(requests.last.cursor, 'c-1');
      expect(requests.last.page, 2);
      expect(cubit.state.data!.map((r) => r.id), ['r-1', 'r-2', 'r-3']);
      expect(cubit.hasMore, isFalse);
      expect(cubit.total, 3);
      expect(cubit.more.value, MoreStatus.idle);
    });

    test('loadMore failure marks the footer as failed and keeps data', () async {
      var calls = 0;
      when(() => repo.feedPage(studentUser, any())).thenAnswer((_) async {
        calls++;
        return calls == 1
            ? Ok(
                PageResult(
                  [_reel('r-1')],
                  nextCursor: 'c-1',
                  hasMore: true,
                ),
              )
            : const Result<PageResult<Reel>>.err(NetworkFailure());
      });
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();

      await cubit.loadMore();

      expect(cubit.more.value, MoreStatus.failed);
      expect(cubit.state.status, LoadStatus.success);
      expect(cubit.state.data!.single.id, 'r-1');
    });

    test('loadMore is a no-op when the first page has no more items', () async {
      when(() => repo.feedPage(studentUser, any())).thenAnswer(
        (_) async => Ok(PageResult([_reel('r-1')])),
      );
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();

      await cubit.loadMore();

      verify(() => repo.feedPage(studentUser, any())).called(1);
    });

    test('like calls toggleLike and refetches the currently loaded depth', () async {
      final requests = <PageRequest>[];
      var loads = 0;
      when(() => repo.feedPage(studentUser, any())).thenAnswer((inv) async {
        requests.add(inv.positionalArguments[1] as PageRequest);
        loads++;
        return Ok(
          PageResult(
            [_reel('r-1', likes: loads == 1 ? 1 : 2), _reel('r-2')],
          ),
        );
      });
      when(() => repo.toggleLike(studentUser, 'r-1')).thenAnswer((_) async => okVoid);
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();

      final seen = <AsyncState<List<Reel>>>[];
      final sub = cubit.stream.listen(seen.add);
      addTearDown(sub.cancel);

      final failure = await cubit.like('r-1');

      expect(failure, isNull);
      verify(() => repo.toggleLike(studentUser, 'r-1')).called(1);
      expect(requests, hasLength(2));
      expect(requests.first.size, 8);
      expect(requests.last.size, 8);
      expect(cubit.state.data!.first.likes, 2);
      expect(cubit.state.busy, isFalse);
      expect(seen.first.busy, isTrue);
    });

    test('a failed like returns the failure without refetching', () async {
      when(() => repo.feedPage(studentUser, any())).thenAnswer(
        (_) async => Ok(PageResult([_reel('r-1')])),
      );
      when(() => repo.toggleLike(studentUser, 'r-1')).thenAnswer(
        (_) async => const Result<void>.err(NotFoundFailure('reel')),
      );
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();

      final failure = await cubit.like('r-1');

      expect(failure, const NotFoundFailure('reel'));
      verify(() => repo.feedPage(studentUser, any())).called(1);
      expect(cubit.state.busy, isFalse);
      expect(cubit.state.status, LoadStatus.success);
      expect(cubit.state.data!.single.id, 'r-1');
    });

    test('react passes the chosen reaction, including removing it', () async {
      when(() => repo.feedPage(studentUser, any())).thenAnswer(
        (_) async => Ok(PageResult([_reel('r-1')])),
      );
      when(() => repo.react(studentUser, 'r-1', any())).thenAnswer((_) async => okVoid);
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();

      expect(await cubit.react('r-1', 'love'), isNull);
      expect(await cubit.react('r-1', null), isNull);

      verify(() => repo.react(studentUser, 'r-1', 'love')).called(1);
      verify(() => repo.react(studentUser, 'r-1', null)).called(1);
      verify(() => repo.feedPage(studentUser, any())).called(3);
    });

    test('save and share delegate to the repository and refetch', () async {
      when(() => repo.feedPage(studentUser, any())).thenAnswer(
        (_) async => Ok(PageResult([_reel('r-1')])),
      );
      when(() => repo.toggleSave(studentUser, 'r-1')).thenAnswer((_) async => okVoid);
      when(() => repo.registerShare(studentUser, 'r-1')).thenAnswer((_) async => okVoid);
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();

      expect(await cubit.save('r-1'), isNull);
      expect(await cubit.share('r-1'), isNull);

      verify(() => repo.toggleSave(studentUser, 'r-1')).called(1);
      verify(() => repo.registerShare(studentUser, 'r-1')).called(1);
      verify(() => repo.feedPage(studentUser, any())).called(3);
    });

    test('a failed share surfaces the failure', () async {
      when(() => repo.feedPage(studentUser, any())).thenAnswer(
        (_) async => Ok(PageResult([_reel('r-1')])),
      );
      when(() => repo.registerShare(studentUser, 'r-1')).thenAnswer(
        (_) async => const Result<void>.err(NetworkFailure()),
      );
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();

      expect(await cubit.share('r-1'), const NetworkFailure());
      expect(cubit.state.busy, isFalse);
    });

    test('closing while the first page loads publishes no data', () async {
      final gate = Completer<Result<PageResult<Reel>>>();
      when(() => repo.feedPage(studentUser, any())).thenAnswer((_) => gate.future);
      final cubit = build();
      final seen = <AsyncState<List<Reel>>>[];
      final sub = cubit.stream.listen(seen.add);

      final loading = cubit.load();
      await Future<void>.delayed(Duration.zero);
      await cubit.close();
      gate.complete(Ok(PageResult([_reel('r-1')])));
      await loading;
      await sub.cancel();

      expect(seen.every((s) => s.data == null), isTrue);
      expect(seen.any((s) => s.status == LoadStatus.success), isFalse);
    });
  });

  group('UploadCubit', () {
    UploadCubit build() => UploadCubit(viewer: studentUser, repo: repo);

    test('starts idle at zero progress', () {
      final cubit = build();
      addTearDown(cubit.close);
      expect(cubit.state, const UploadState());
    });

    test('start publishes progress events until done', () async {
      when(
        () => repo.upload(
          studentUser,
          title: any(named: 'title'),
          description: any(named: 'description'),
          media: any(named: 'media'),
        ),
      ).thenAnswer(
        (_) => Stream.fromIterable(const [
          UploadProgress(0.25),
          UploadProgress(0.75),
          UploadProgress(1, done: true, reelId: 'r-9'),
        ]),
      );
      final cubit = build();
      addTearDown(cubit.close);
      final seen = <UploadState>[];
      final sub = cubit.stream.listen(seen.add);
      addTearDown(sub.cancel);

      await cubit.start('Title', 'Description', '/media/picked.mp4');
      await Future<void>.delayed(Duration.zero);

      expect(seen, const [
        UploadState(uploading: true),
        UploadState(fraction: 0.25, uploading: true),
        UploadState(fraction: 0.75, uploading: true),
        UploadState(fraction: 1, done: true),
      ]);
      verify(
        () => repo.upload(
          studentUser,
          title: 'Title',
          description: 'Description',
          media: '/media/picked.mp4',
        ),
      ).called(1);
    });

    test('a Failure stream error surfaces as the failure state', () async {
      when(
        () => repo.upload(
          studentUser,
          title: any(named: 'title'),
          description: any(named: 'description'),
          media: any(named: 'media'),
        ),
      ).thenAnswer(
        (_) => Stream.fromIterable(const [UploadProgress(0.5)]).followedByError(
          const ValidationFailure('video too large'),
        ),
      );
      final cubit = build();
      addTearDown(cubit.close);

      await cubit.start('Title', 'Description', '/media/picked.mp4');

      expect(cubit.state.failure, const ValidationFailure('video too large'));
      expect(cubit.state.uploading, isFalse);
      expect(cubit.state.done, isFalse);
    });

    test('an unexpected stream error is wrapped in UnexpectedFailure', () async {
      when(
        () => repo.upload(
          studentUser,
          title: any(named: 'title'),
          description: any(named: 'description'),
          media: any(named: 'media'),
        ),
      ).thenAnswer(
        (_) => Stream<UploadProgress>.error(StateError('disk full')),
      );
      final cubit = build();
      addTearDown(cubit.close);

      await cubit.start('Title', 'Description', '/media/picked.mp4');

      expect(cubit.state.failure, isA<UnexpectedFailure>());
      expect(cubit.state.uploading, isFalse);
    });

    test('closing mid-upload stops further emissions', () async {
      final controller = StreamController<UploadProgress>();
      when(
        () => repo.upload(
          studentUser,
          title: any(named: 'title'),
          description: any(named: 'description'),
          media: any(named: 'media'),
        ),
      ).thenAnswer((_) => controller.stream);
      final cubit = build();
      final seen = <UploadState>[];
      final sub = cubit.stream.listen(seen.add);

      final uploading = cubit.start('Title', 'Description', '/media/picked.mp4');
      await Future<void>.delayed(Duration.zero);
      controller.add(const UploadProgress(0.5));
      await Future<void>.delayed(Duration.zero);
      await cubit.close();
      controller.add(const UploadProgress(1, done: true));
      await controller.close();
      await uploading;
      await sub.cancel();

      expect(seen, const [
        UploadState(uploading: true),
        UploadState(fraction: 0.5, uploading: true),
      ]);
    });
  });
}

extension<T> on Stream<T> {
  Stream<T> followedByError(Object error) async* {
    yield* this;
    throw error;
  }
}
