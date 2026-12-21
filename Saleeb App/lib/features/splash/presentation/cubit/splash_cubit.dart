import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/core/config/app_config.dart';
import 'package:saleeb_app/core/storage/local_storage.dart';
import 'package:saleeb_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:saleeb_app/features/onboarding/domain/onboarding_repository.dart';

enum SplashTarget { studentHome, servantHome, onboarding, login }

/// Keeps the splash up for a minimum time, waits for the session lookup and
/// then decides where the app goes next.
class SplashCubit extends Cubit<SplashTarget?> {
  SplashCubit({
    required AuthBloc authBloc,
    required this._storage,
    this._onboarding,
    this._duration = AppConfig.splashDuration,
  }) : _auth = authBloc,
       super(null);

  final AuthBloc _auth;
  final LocalStorage _storage;
  final OnboardingRepository? _onboarding;
  final Duration _duration;

  Future<void> start() async {
    await Future<void>.delayed(_duration);
    if (_auth.state.status == AuthStatus.unknown) {
      await _auth.stream.firstWhere((s) => s.status != AuthStatus.unknown);
    }
    if (isClosed) return;
    final user = _auth.state.user;
    // A new onboarding revision is shown again to people who already saw an
    // older one.
    var seen = _storage.onboardingSeen;
    if (seen && _onboarding != null) {
      final cfg = (await _onboarding.published()).valueOrNull;
      if (cfg != null && _storage.onboardingSeenRevision < cfg.revision) seen = false;
    }
    if (isClosed) return;
    emit(
      user != null
          ? (user.isStudent
                ? SplashTarget.studentHome
                : SplashTarget.servantHome)
          : (seen
                ? SplashTarget.login
                : SplashTarget.onboarding),
    );
  }
}
