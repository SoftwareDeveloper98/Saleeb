import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/features/attendance/domain/entities/scan_outcome.dart';
import 'package:saleeb_app/features/attendance/domain/failures/attendance_failures.dart';
import 'package:saleeb_app/features/attendance/domain/usecases/attendance_usecases.dart';

enum ScannerPhase { scanning, validating, done }

class ScannerState extends Equatable {
  const ScannerState({
    this.phase = ScannerPhase.scanning,
    this.outcome,
    this.scanned = 0,
  });

  final ScannerPhase phase;
  final ScanOutcome? outcome;
  final int scanned;

  @override
  List<Object?> get props => [phase, outcome, scanned];
}

class ScannerCubit extends Cubit<ScannerState> {
  ScannerCubit({
    required this.sessionId,
    required this.servantId,
    required ScanAttendance scanAttendance,
  }) : _scan = scanAttendance,
       super(const ScannerState());

  final String sessionId;
  final String servantId;
  final ScanAttendance _scan;

  /// Called by the camera with the decoded text.
  Future<void> onDetected(String raw) async {
    if (state.phase != ScannerPhase.scanning) return; // ignore repeated frames
    emit(ScannerState(phase: ScannerPhase.validating, scanned: state.scanned));
    final result = await _scan(
      sessionId: sessionId,
      servantId: servantId,
      rawCode: raw,
    );
    if (isClosed) return;
    final outcome = result.fold(
      onFailure: (f) => ScanOutcome.failure(
        f is AttendanceFailure ? f : const InvalidQrFailure(),
      ),
      onSuccess: ScanOutcome.success,
    );
    emit(
      ScannerState(
        phase: ScannerPhase.done,
        outcome: outcome,
        scanned: state.scanned + (outcome.isSuccess ? 1 : 0),
      ),
    );
  }

  /// Back to scanning after the result screen.
  void resume() => emit(ScannerState(scanned: state.scanned));

}
