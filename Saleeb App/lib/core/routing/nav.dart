import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/app/route_guard.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/auth/presentation/bloc/auth_bloc.dart';

/// Routes that only redirect elsewhere (see app_router.dart).
const _routeAliases = <String, String>{
  AppRoutes.offers: AppRoutes.studentShop,
  AppRoutes.redemptions: '${AppRoutes.studentShop}/orders',
};

const _shellRoots = <String>[
  AppRoutes.studentHome,
  AppRoutes.studentCompetition,
  AppRoutes.studentReels,
  AppRoutes.studentShop,
  AppRoutes.studentAccount,
];

extension AppNav on BuildContext {
  /// Last signed-in user. While signing out, AuthBloc drops the user one
  /// frame before the router leaves the signed-in pages, and those pages still
  /// rebuild once; they get this user instead of a null crash.
  static AppUser? _lastUser;

  /// The signed-in user (routes below the auth gate may rely on it).
  AppUser get me {
    final user = read<AuthBloc>().state.user;
    if (user != null) return _lastUser = user;
    final last = _lastUser;
    if (last != null) return last;
    throw StateError('context.me used with no signed-in user');
  }

  AppUser? get meOrNull => read<AuthBloc>().state.user;

  /// Opens [path] on top of the current page, but only if the route guard
  /// would let this user in. A guard redirect during a push makes go_router
  /// stack a second copy of the shell (duplicate page / navigator keys, red
  /// screen), so a denied target shows a message instead of navigating.
  Future<void> pushGuarded(String path) async {
    final user = meOrNull;
    // Alias routes redirect to another page; guard the page that really opens,
    // otherwise a role can slip into a second copy of a shell it cannot use.
    path = _routeAliases[path] ?? path;
    if (user != null && !RouteGuard.allowed(user, path)) {
      ScaffoldMessenger.maybeOf(this)
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(t('state.unauthorized'))));
      return;
    }
    // Pages that live INSIDE a tab of the student shell (shop, wallet, ...)
    // are opened with go: pushing them from another tab stacks a second copy
    // of the whole shell (duplicate navigator keys, red screen).
    if (_shellRoots.any((r) => path == r || path.startsWith('$r/'))) {
      go(path);
      return;
    }
    await push<Object?>(path);
  }

  /// Back button that also works when the page was opened by a deep link
  /// (nothing to pop): goes to the role's home instead.
  void backOrHome() {
    if (canPop()) {
      pop();
    } else {
      go(AppRoutes.homeFor(meOrNull?.isStudent ?? true));
    }
  }
}
