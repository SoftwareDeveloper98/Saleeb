import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/hot_campaigns/domain/hot_campaign_models.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_models.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_repository.dart';

enum WheelLoad { loading, ready, error }

class WheelState {
  const WheelState({this.manager = false, this.load = WheelLoad.loading, this.wheels = const [], this.selectedId, this.status, this.settings = const WheelSettings(), this.failure});

  /// Wheel managers (admin) see every wheel, including drafts, to review and
  /// edit them; their test spins are never recorded.
  final bool manager;
  final WheelLoad load;
  final List<LuckyWheel> wheels;
  final String? selectedId;
  final WheelStatus? status;
  final WheelSettings settings;
  final Failure? failure;

  WheelState copyWith({WheelLoad? load, List<LuckyWheel>? wheels, String? selectedId, WheelStatus? status, bool clearStatus = false, WheelSettings? settings, Failure? failure}) => WheelState(
    manager: manager,
    load: load ?? this.load,
    wheels: wheels ?? this.wheels,
    selectedId: selectedId ?? this.selectedId,
    status: clearStatus ? null : (status ?? this.status),
    settings: settings ?? this.settings,
    failure: failure,
  );
}

/// Student side of the wheel: loads the live wheels and the student's status.
/// Spinning itself is a repository call made by the page (it must drive the
/// animation from the returned outcome).
class WheelCubit extends Cubit<WheelState> {
  WheelCubit(this._repo, this._user, {bool manager = false}) : super(WheelState(manager: manager));

  final WheelRepository _repo;
  final AppUser _user;

  WheelRepository get repo => _repo;

  Future<void> load({String? select}) async {
    emit(state.copyWith(load: WheelLoad.loading));
    final settings = (await _repo.settings()).valueOrNull ?? const WheelSettings();
    final wheels = state.manager
        ? (await _repo.allWheels(_user)).fold<Result<List<LuckyWheel>>>(onFailure: (f) => Result.err(f), onSuccess: (l) => Result.ok([for (final w in l) if (!w.archived) w]))
        : await _repo.liveWheels(_user);
    if (isClosed) return;
    // A Hot Campaign page opens on the campaign's own wheel, which is not in
    // the normal "live wheels" list: add it (and show only it).
    if (select != null && isHotWheelId(select)) {
      final hot = await _repo.hotWheel(_user, select);
      if (isClosed) return;
      switch (hot) {
        case Err<LuckyWheel>(:final failure):
          emit(state.copyWith(load: WheelLoad.error, failure: failure));
        case Ok<LuckyWheel>(:final value):
          emit(state.copyWith(load: WheelLoad.ready, wheels: [value], selectedId: value.id, settings: settings, clearStatus: true));
          await _status(value.id);
      }
      return;
    }
    switch (wheels) {
      case Err<List<LuckyWheel>>(:final failure):
        emit(state.copyWith(load: WheelLoad.error, failure: failure));
      case Ok<List<LuckyWheel>>(:final value):
        if (value.isEmpty) {
          emit(WheelState(manager: state.manager, load: WheelLoad.ready, settings: settings));
          return;
        }
        final id = select ?? (value.any((w) => w.id == state.selectedId) ? state.selectedId! : value.first.id);
        emit(state.copyWith(load: WheelLoad.ready, wheels: value, selectedId: id, settings: settings, clearStatus: true));
        await _status(id);
    }
  }

  Future<void> choose(String id) async {
    emit(state.copyWith(selectedId: id, clearStatus: true));
    await _status(id);
  }

  Future<void> refreshStatus() async {
    final id = state.selectedId;
    if (id != null) await _status(id);
  }

  Future<void> _status(String id) async {
    final r = await _repo.status(_user, id);
    if (isClosed) return;
    switch (r) {
      case Ok<WheelStatus>(:final value):
        emit(state.copyWith(status: value, load: WheelLoad.ready));
      case Err<WheelStatus>(:final failure):
        emit(state.copyWith(load: WheelLoad.error, failure: failure));
    }
  }
}
