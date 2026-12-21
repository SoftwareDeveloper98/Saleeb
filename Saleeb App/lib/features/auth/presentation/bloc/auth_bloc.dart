import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/core/usecase/usecase.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/auth/domain/usecases/auth_usecases.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => const [];
}

/// Restores the persisted session when the app starts.
final class AuthStarted extends AuthEvent {
  const AuthStarted();
}

final class AuthSignedIn extends AuthEvent {
  const AuthSignedIn(this.user);

  final AppUser user;

  @override
  List<Object?> get props => [user];
}

final class AuthUserRefreshed extends AuthEvent {
  const AuthUserRefreshed();
}

final class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

class AuthState extends Equatable {
  const AuthState._(this.status, this.user);

  const AuthState.unknown() : this._(AuthStatus.unknown, null);

  const AuthState.authenticated(AppUser user)
    : this._(AuthStatus.authenticated, user);

  const AuthState.unauthenticated() : this._(AuthStatus.unauthenticated, null);

  final AuthStatus status;
  final AppUser? user;

  bool get isAuthenticated => status == AuthStatus.authenticated;

  @override
  List<Object?> get props => [status, user];
}

/// Session state of the whole app. The router listens to it for redirects.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  /// Called at the very start of logout (see `SessionScope.end`).
  final Future<void> Function()? onSessionEnding;

  AuthBloc({
    required this._restoreSession,
    required this._logOut,
    required this._refreshUser,
    this.onSessionEnding,
  }) : super(const AuthState.unknown()) {
    on<AuthStarted>(_onStarted);
    on<AuthSignedIn>(
      (event, emit) => emit(AuthState.authenticated(event.user)),
    );
    on<AuthUserRefreshed>(_onRefreshed);
    on<AuthLogoutRequested>(_onLogout);
  }

  final RestoreSession _restoreSession;
  final LogOut _logOut;
  final RefreshUser _refreshUser;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    final result = await _restoreSession(const NoParams());
    final user = result.valueOrNull;
    emit(
      user == null
          ? const AuthState.unauthenticated()
          : AuthState.authenticated(user),
    );
  }

  Future<void> _onRefreshed(
    AuthUserRefreshed event,
    Emitter<AuthState> emit,
  ) async {
    final current = state.user;
    if (current == null) return;
    final result = await _refreshUser(current.id);
    final user = result.valueOrNull;
    if (user != null) emit(AuthState.authenticated(user));
  }

  Future<void> _onLogout(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    // First: invalidate in-flight work and wipe the previous user's protected
    // state, so nothing late can repopulate it while the session is closing.
    await onSessionEnding?.call();
    await _logOut(const NoParams());
    emit(const AuthState.unauthenticated());
  }
}
