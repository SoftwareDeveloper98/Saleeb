import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/sessions_cubit.dart';
import 'package:saleeb_app/features/community/domain/community_domain.dart';

class CommunityState extends Equatable {
  const CommunityState({
    this.status = LoadStatus.loading,
    this.feed,
    this.selectedIfeeh,
    this.sending = false,
  });

  final LoadStatus status;
  final CommunityFeed? feed;
  final String? selectedIfeeh;
  final bool sending;

  @override
  List<Object?> get props => [status, feed, selectedIfeeh, sending];
}

class CommunityCubit extends Cubit<CommunityState> {
  CommunityCubit({
    required this.userId,
    required this._getFeed,
    required PostIfeeh postIfeeh,
    required this._react,
  }) : _post = postIfeeh,
       super(const CommunityState());

  final String userId;
  final GetCommunityFeed _getFeed;
  final PostIfeeh _post;
  final ReactToPost _react;

  Future<void> load({bool silent = false}) async {
    if (!silent) emit(const CommunityState());
    final result = await _getFeed();
    if (isClosed) return;
    result.fold(
      onFailure: (_) => emit(const CommunityState(status: LoadStatus.failure)),
      onSuccess: (f) => emit(
        CommunityState(
          status: LoadStatus.success,
          feed: f,
          selectedIfeeh:
              state.selectedIfeeh ?? (f.ifeehs.isEmpty ? null : f.ifeehs.first),
        ),
      ),
    );
  }

  void select(String ifeeh) => emit(
    CommunityState(
      status: state.status,
      feed: state.feed,
      selectedIfeeh: ifeeh,
    ),
  );

  Future<void> send() async {
    final text = state.selectedIfeeh;
    if (text == null || state.sending) return;
    emit(
      CommunityState(
        status: state.status,
        feed: state.feed,
        selectedIfeeh: text,
        sending: true,
      ),
    );
    await _post(authorId: userId, text: text);
    await load(silent: true);
  }

  Future<void> react(String postId, Reaction reaction) async {
    await _react(postId: postId, reaction: reaction);
    await load(silent: true);
  }
}
