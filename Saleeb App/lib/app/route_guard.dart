import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/auth/rbac.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/auth/presentation/bloc/auth_bloc.dart';

/// Role-based access rules. A pure function so it can be unit-tested and so
/// no screen can be reached by the wrong role, even through a deep link.
///
/// * Unknown session: everything waits on splash and remembers the target in
///   `?from=` so a cold-start deep link is not lost.
/// * Signed out: only public pages; any other target goes to login with
///   `?from=` and resumes after sign-in.
/// * Signed in: `/student/*` for students only, `/servant/*` for staff only,
///   `/shared/*` for everyone, `/staff/*` through [Rbac.canAccessPath].
abstract final class RouteGuard {
  static const _publicPaths = {
    AppRoutes.splash,
    AppRoutes.onboarding,
    AppRoutes.login,
    AppRoutes.register,
    AppRoutes.forgotPassword,
  };

  static String _withFrom(String base, String target) =>
      '$base?from=${Uri.encodeComponent(target)}';

  /// `true` when [path] may be opened by [user].
  static bool allowed(AppUser user, String path) {
    if (path.startsWith('/servant')) return user.isStaff;
    if (path.startsWith('/student')) return user.isStudent;
    if (path.startsWith('/dash')) return user.isStaff && Rbac.canAccessPath(user, path);
    if (path.startsWith('/staff')) return user.isStaff && Rbac.canAccessPath(user, path);
    return true;
  }

  /// Returns the path to redirect to, or `null` to allow [location].
  static String? redirect(AuthState auth, String location, {String? from}) {
    final target = (from != null && from.startsWith('/') && !from.startsWith('//')) ? from : null;
    if (auth.status == AuthStatus.unknown) {
      if (location == AppRoutes.splash) return null;
      return _withFrom(AppRoutes.splash, location);
    }
    final user = auth.user;
    if (user == null) {
      if (!_publicPaths.contains(location)) return _withFrom(AppRoutes.login, location);
      return null;
    }
    // A temporary / manager-set password must be replaced before anything else.
    if (user.mustChangePassword) return location == AppRoutes.changePassword ? null : AppRoutes.changePassword;
    if (location == AppRoutes.login ||
        location == AppRoutes.register ||
        location == AppRoutes.onboarding ||
        (location == AppRoutes.splash && target != null)) {
      if (target != null && !_publicPaths.contains(target) && allowed(user, target)) return target;
      return AppRoutes.homeFor(user.isStudent);
    }
    if (!allowed(user, location)) {
      // A student opening a servant page (or the reverse) lands on their home.
      return AppRoutes.homeFor(user.isStudent);
    }
    return null;
  }
}
