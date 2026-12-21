import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/features/attendance/domain/entities/attendance_entities.dart';
import 'package:saleeb_app/features/attendance/domain/failures/attendance_failures.dart';
import 'package:saleeb_app/features/attendance/domain/usecases/attendance_usecases.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/sessions_cubit.dart';

class SessionDetailState extends Equatable {
  const SessionDetailState({
    this.status = LoadStatus.loading,
    this.details,
    this.query = '',
    this.busy = false,
    this.failure,
    this.notice,
  });

  final LoadStatus status;
  final SessionDetails? details;
  final String query;
  final bool busy;
  final Failure? failure;

  /// One-shot message shown as a snackbar after an action.
  final String? notice;

  List<SessionRow> get visibleRows {
    final rows = details?.rows ?? const <SessionRow>[];
    final q = query.trim();
    if (q.isEmpty) return rows;
    return rows
        .where((r) => r.student.name.toLowerCase().contains(q.toLowerCase()))
        .toList();
  }

  SessionDetailState copyWith({
    LoadStatus? status,
    SessionDetails? details,
    String? query,
    bool? busy,
    Failure? failure,
    String? notice,
  }) => SessionDetailState(
    status: status ?? this.status,
    details: details ?? this.details,
    query: query ?? this.query,
    busy: busy ?? this.busy,
    failure: failure,
    notice: notice,
  );

  @override
  List<Object?> get props => [status, details, query, busy, failure, notice];
}

class SessionDetailCubit extends Cubit<SessionDetailState> {
  SessionDetailCubit({
    required this.sessionId,
    required this.servantId,
    required this._getDetails,
    required SetSessionOpen setSessionOpen,
    required MarkAttendanceManually markManually,
  }) : _setOpen = setSessionOpen,
       _mark = markManually,
       super(const SessionDetailState());

  final String sessionId;
  final String servantId;
  final GetSessionDetails _getDetails;
  final SetSessionOpen _setOpen;
  final MarkAttendanceManually _mark;

  Future<void> load({bool silent = false}) async {
    if (!silent) emit(const SessionDetailState());
    final result = await _getDetails(
      sessionId: sessionId,
      servantId: servantId,
    );
    if (isClosed) return;
    result.fold(
      onFailure: (f) => emit(
        SessionDetailState(
          status: LoadStatus.failure,
          failure: f,
          query: state.query,
        ),
      ),
      onSuccess: (d) => emit(
        state.copyWith(status: LoadStatus.success, details: d, busy: false),
      ),
    );
  }

  void setQuery(String query) => emit(state.copyWith(query: query));

  Future<void> toggleOpen() async {
    final session = state.details?.session;
    if (session == null || state.busy) return;
    emit(state.copyWith(busy: true));
    final result = await _setOpen(
      sessionId: sessionId,
      servantId: servantId,
      open: !session.isOpen,
    );
    if (isClosed) return;
    await result.fold(
      onFailure: (f) async => emit(state.copyWith(busy: false, failure: f)),
      onSuccess: (s) async {
        await load(silent: true);
        emit(
          state.copyWith(
            notice: s.isOpen
                ? tr('attendance.notice.open')
                : tr('attendance.notice.closed'),
          ),
        );
      },
    );
  }

  Future<void> markManually(String studentId, AttendanceStatus status) async {
    if (state.busy) return;
    emit(state.copyWith(busy: true));
    final result = await _mark(
      sessionId: sessionId,
      servantId: servantId,
      studentId: studentId,
      status: status,
    );
    if (isClosed) return;
    await result.fold(
      onFailure: (f) async => emit(state.copyWith(busy: false, failure: f)),
      onSuccess: (_) async {
        await load(silent: true);
        emit(state.copyWith(notice: tr('attendance.notice.marked', {'status': status.label})));
      },
    );
  }

  /// Message for the last [failure], if it is an attendance failure.
  static bool isUnauthorized(Failure? f) => f is UnauthorizedServantFailure;
}
