import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/core/performance/lifecycle_timer.dart';
import 'package:saleeb_app/features/user_qr/domain/entities/user_qr.dart';
import 'package:saleeb_app/features/user_qr/domain/usecases/get_user_qr.dart';

enum UserQrStatus { loading, ready, failure }

class UserQrState extends Equatable {
  const UserQrState({
    this.status = UserQrStatus.loading,
    this.qr,
    this.secondsLeft = 0,
  });

  final UserQrStatus status;
  final UserQr? qr;
  final int secondsLeft;

  bool get expired => status == UserQrStatus.ready && secondsLeft <= 0;

  @override
  List<Object?> get props => [status, qr, secondsLeft];
}

/// Loads the personal QR and replaces it automatically before it expires.
class UserQrCubit extends Cubit<UserQrState> {
  UserQrCubit(this._getUserQr) : super(const UserQrState());

  final GetUserQr _getUserQr;
  LifecyclePeriodicTimer? _timer;

  Future<void> load() async {
    _timer?.dispose();
    _timer = null;
    emit(const UserQrState());
    final result = await _getUserQr();
    if (isClosed) return;
    result.fold(
      onFailure: (_) => emit(const UserQrState(status: UserQrStatus.failure)),
      onSuccess: (qr) {
        final left = qr.secondsLeft();
        emit(UserQrState(status: UserQrStatus.ready, qr: qr, secondsLeft: left));
        if (left > 0) {
          _timer = LifecyclePeriodicTimer(
            interval: const Duration(seconds: 1),
            skipWhileBusy: true,
            onTick: _tick,
          );
        }
      },
    );
  }

  void _tick() {
    final qr = state.qr;
    if (qr == null || isClosed) return;
    final left = qr.secondsLeft();
    if (left <= 0) {
      _timer?.dispose();
      _timer = null;
      load();
    } else {
      emit(
        UserQrState(status: UserQrStatus.ready, qr: qr, secondsLeft: left),
      );
    }
  }

  @override
  Future<void> close() {
    _timer?.dispose();
    _timer = null;
    return super.close();
  }
}
