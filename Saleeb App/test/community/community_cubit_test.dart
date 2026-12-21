import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/sessions_cubit.dart';
import 'package:saleeb_app/features/community/domain/community_domain.dart';
import 'package:saleeb_app/features/community/presentation/cubit/community_cubit.dart';

import '../helpers/fake_repositories.dart';

class _MockCommunityRepository extends Mock implements CommunityRepository {}

CommunityPost _post(String id, {int hearts = 0, int claps = 0}) =>
    CommunityPost(
      id: id,
      authorName: 'Author',
      text: 'Post $id',
      createdAt: DateTime.utc(2026, 12, 19, 10),
      hearts: hearts,
      claps: claps,
    );

CommunityFeed _feed({List<String> ifeehs = const ['First', 'Second']}) =>
    CommunityFeed(posts: [_post('p-1', hearts: 1)], ifeehs: ifeehs);

void main() {
  late _MockCommunityRepository repo;

  setUpAll(() {
    registerFallbackValue(Reaction.heart);
  });

  setUp(() {
    repo = _MockCommunityRepository();
  });

  CommunityCubit build() => CommunityCubit(
    userId: 'u-1',
    getFeed: GetCommunityFeed(repo),
    postIfeeh: PostIfeeh(repo),
    react: ReactToPost(repo),
  );

  test('starts loading with no feed', () {
    final cubit = build();
    addTearDown(cubit.close);
    expect(cubit.state.status, LoadStatus.loading);
    expect(cubit.state.feed, isNull);
    expect(cubit.state.selectedIfeeh, isNull);
    expect(cubit.state.sending, isFalse);
  });

  test('load publishes the feed and selects the first quick phrase', () async {
    final feed = _feed();
    when(() => repo.getFeed()).thenAnswer((_) async => Ok(feed));
    final cubit = build();
    addTearDown(cubit.close);
    final seen = <CommunityState>[];
    final sub = cubit.stream.listen(seen.add);
    addTearDown(sub.cancel);

    await cubit.load();
    await Future<void>.delayed(Duration.zero);

    expect(seen, [
      const CommunityState(),
      CommunityState(
        status: LoadStatus.success,
        feed: feed,
        selectedIfeeh: 'First',
      ),
    ]);
    expect(cubit.state.feed, feed);
    expect(cubit.state.selectedIfeeh, 'First');
  });

  test('load leaves no selection when there are no quick phrases', () async {
    when(() => repo.getFeed()).thenAnswer((_) async => Ok(_feed(ifeehs: [])));
    final cubit = build();
    addTearDown(cubit.close);

    await cubit.load();

    expect(cubit.state.status, LoadStatus.success);
    expect(cubit.state.selectedIfeeh, isNull);
  });

  test('silent reload keeps the chosen phrase, a full reload resets it', () async {
    final first = _feed();
    final updated = CommunityFeed(
      posts: [_post('p-1', hearts: 9)],
      ifeehs: first.ifeehs,
    );
    var calls = 0;
    when(() => repo.getFeed()).thenAnswer(
      (_) async => Ok(calls++ == 0 ? first : updated),
    );
    final cubit = build();
    addTearDown(cubit.close);
    await cubit.load();

    cubit.select('Second');
    expect(cubit.state.selectedIfeeh, 'Second');

    final seen = <CommunityState>[];
    final sub = cubit.stream.listen(seen.add);
    addTearDown(sub.cancel);

    await cubit.load(silent: true);
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.selectedIfeeh, 'Second');
    expect(cubit.state.feed, updated);
    expect(seen, [
      CommunityState(
        status: LoadStatus.success,
        feed: updated,
        selectedIfeeh: 'Second',
      ),
    ], reason: 'silent reload must not emit a loading state');

    await cubit.load();
    expect(cubit.state.selectedIfeeh, 'First');
  });

  test('load failure reports a failure state with no feed', () async {
    when(() => repo.getFeed()).thenAnswer(
      (_) async => const Result<CommunityFeed>.err(NetworkFailure()),
    );
    final cubit = build();
    addTearDown(cubit.close);
    final seen = <CommunityState>[];
    final sub = cubit.stream.listen(seen.add);
    addTearDown(sub.cancel);

    await cubit.load();
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state, const CommunityState(status: LoadStatus.failure));
    expect(seen.last, const CommunityState(status: LoadStatus.failure));
  });

  test('select keeps the loaded feed and changes the chosen phrase', () async {
    final feed = _feed();
    when(() => repo.getFeed()).thenAnswer((_) async => Ok(feed));
    final cubit = build();
    addTearDown(cubit.close);
    await cubit.load();

    cubit.select('Second');

    expect(cubit.state.selectedIfeeh, 'Second');
    expect(cubit.state.feed, feed);
    expect(cubit.state.status, LoadStatus.success);
  });

  test('send is a no-op without a selected phrase', () async {
    when(() => repo.getFeed()).thenAnswer((_) async => Ok(_feed(ifeehs: [])));
    final cubit = build();
    addTearDown(cubit.close);
    await cubit.load();

    await cubit.send();

    verifyNever(
      () => repo.post(authorId: any(named: 'authorId'), text: any(named: 'text')),
    );
  });

  test('send posts the chosen phrase and silently reloads the feed', () async {
    final first = _feed();
    final second = CommunityFeed(
      posts: [_post('p-2', hearts: 2), _post('p-1', hearts: 1)],
      ifeehs: first.ifeehs,
    );
    var feedCalls = 0;
    when(() => repo.getFeed()).thenAnswer(
      (_) async => Ok(feedCalls++ == 0 ? first : second),
    );
    when(
      () => repo.post(authorId: any(named: 'authorId'), text: any(named: 'text')),
    ).thenAnswer((_) async => okVoid);
    final cubit = build();
    addTearDown(cubit.close);
    await cubit.load();
    final seen = <CommunityState>[];
    final sub = cubit.stream.listen(seen.add);
    addTearDown(sub.cancel);

    await cubit.send();
    await Future<void>.delayed(Duration.zero);

    verify(() => repo.post(authorId: 'u-1', text: 'First')).called(1);
    expect(feedCalls, 2);
    expect(seen.first.sending, isTrue);
    expect(seen.first.selectedIfeeh, 'First');
    expect(cubit.state.sending, isFalse);
    expect(cubit.state.feed, second);
    expect(cubit.state.selectedIfeeh, 'First');
  });

  test('send ignores a second tap while the first is in flight', () async {
    final gate = Completer<Result<void>>();
    when(() => repo.getFeed()).thenAnswer((_) async => Ok(_feed()));
    when(
      () => repo.post(authorId: any(named: 'authorId'), text: any(named: 'text')),
    ).thenAnswer((_) => gate.future);
    final cubit = build();
    addTearDown(cubit.close);
    await cubit.load();

    final first = cubit.send();
    expect(cubit.state.sending, isTrue);
    await cubit.send();
    gate.complete(okVoid);
    await first;

    verify(
      () => repo.post(authorId: 'u-1', text: 'First'),
    ).called(1);
    expect(cubit.state.sending, isFalse);
  });

  test('react records the reaction and reloads the feed', () async {
    final first = _feed();
    final second = CommunityFeed(
      posts: [_post('p-1', hearts: 2)],
      ifeehs: first.ifeehs,
    );
    var feedCalls = 0;
    when(() => repo.getFeed()).thenAnswer(
      (_) async => Ok(feedCalls++ == 0 ? first : second),
    );
    when(
      () => repo.react(
        postId: any(named: 'postId'),
        reaction: any(named: 'reaction'),
      ),
    ).thenAnswer((_) async => okVoid);
    final cubit = build();
    addTearDown(cubit.close);
    await cubit.load();

    await cubit.react('p-1', Reaction.heart);

    verify(() => repo.react(postId: 'p-1', reaction: Reaction.heart)).called(1);
    expect(feedCalls, 2);
    expect(cubit.state.feed!.posts.single.hearts, 2);
    expect(cubit.state.selectedIfeeh, 'First');
  });

  test('closing while loading emits nothing', () async {
    final gate = Completer<Result<CommunityFeed>>();
    when(() => repo.getFeed()).thenAnswer((_) => gate.future);
    final cubit = build();
    final seen = <CommunityState>[];
    final sub = cubit.stream.listen(seen.add);

    final loading = cubit.load();
    await cubit.close();
    gate.complete(Ok(_feed()));
    await loading;
    await sub.cancel();

    expect(seen, [const CommunityState()]);
  });
}
