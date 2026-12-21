import 'package:equatable/equatable.dart';
import 'package:saleeb_app/features/attendance/domain/entities/attendance_entities.dart';
import 'package:saleeb_app/features/attendance/domain/failures/attendance_failures.dart';

/// The result of one scan, passed to the result screen.
class ScanOutcome extends Equatable {
  const ScanOutcome.success(ScanSuccess this.success) : failure = null;

  const ScanOutcome.failure(AttendanceFailure this.failure) : success = null;

  final ScanSuccess? success;
  final AttendanceFailure? failure;

  bool get isSuccess => success != null;

  @override
  List<Object?> get props => [success, failure];
}
