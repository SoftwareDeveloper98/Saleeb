import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/core/performance/lifecycle_timer.dart';
import 'package:saleeb_app/features/attendance/domain/entities/attendance_entities.dart';
import 'package:saleeb_app/features/attendance/domain/usecases/attendance_usecases.dart';

enum StudentQrStatus { loading, ready, failure }

class StudentQrState extends Equatable {
  const StudentQrState({
    this.status = StudentQrStatus.loading,
    this.qr,
    this.secondsLeft = 0,
  });

  final StudentQrStatus status;
  final StudentQrCode? qr;
  final int secondsLeft;

  @override
  List<Object?> get props => [status, qr, secondsLeft];
}

/// Loads the student's QR and refreshes it automatically before it expires.
class StudentQrCubit extends Cubit<StudentQrState> {
  StudentQrCubit({required this.studentId, required this._getStudentQr})
    : super(const StudentQrState());

  final String studentId;
  final GetStudentQr _getStudentQr;
  LifecyclePeriodicTimer? _timer;

  Future<void> load() async {
    _timer?.dispose();
    _timer = null;
    emit(const StudentQrState());
    final result = await _getStudentQr(studentId);
    if (isClosed) return;
    result.fold(
      onFailure: (_) =>
          emit(const StudentQrState(status: StudentQrStatus.failure)),
      onSuccess: (qr) {
        emit(
          StudentQrState(
            status: StudentQrStatus.ready,
            qr: qr,
            secondsLeft: _remaining(qr),
          ),
        );
        _timer = LifecyclePeriodicTimer(
          interval: const Duration(seconds: 1),
          skipWhileBusy: true,
          onTick: _tick,
        );
      },
    );
  }

  int _remaining(StudentQrCode qr) =>
      qr.expiresAt.difference(DateTime.now()).inSeconds.clamp(0, 1 << 30);

  void _tick() {
    final qr = state.qr;
    if (qr == null || isClosed) return;
    final left = _remaining(qr);
    if (left <= 0) {
      _timer?.dispose();
      _timer = null;
      load();
    } else {
      emit(
        StudentQrState(
          status: StudentQrStatus.ready,
          qr: qr,
          secondsLeft: left,
        ),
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
