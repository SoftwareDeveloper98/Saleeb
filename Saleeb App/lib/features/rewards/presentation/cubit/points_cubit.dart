import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/features/rewards/domain/usecases/rewards_usecases.dart';

class PointsState extends Equatable {
  const PointsState({this.balance = 0, this.loaded = false});

  final int balance;
  final bool loaded;

  @override
  List<Object?> get props => [balance, loaded];
}

/// App-scoped Stafro balance of the signed-in student.
class PointsCubit extends Cubit<PointsState> {
  PointsCubit(this._getBalance) : super(const PointsState());

  final GetPointsBalance _getBalance;
  String? _studentId;

  Future<void> start(String studentId) async {
    _studentId = studentId;
    await refresh();
  }

  Future<void> refresh() async {
    final id = _studentId;
    if (id == null) return;
    final result = await _getBalance(id);
    if (isClosed) return;
    final balance = result.valueOrNull;
    if (balance != null) emit(PointsState(balance: balance, loaded: true));
  }

  void setBalance(int balance) =>
      emit(PointsState(balance: balance, loaded: true));

  void reset() {
    _studentId = null;
    emit(const PointsState());
  }
}
