import 'dart:async';

import 'package:flutter/material.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/home_config/presentation/home_presets.dart';
import 'package:saleeb_app/features/internal_onboarding/domain/tour_repository.dart';
import 'package:saleeb_app/features/internal_onboarding/presentation/tour_dialog.dart';

/// Decides *when* an in-app tour appears and records what the user did.
///
/// Called by the app shell whenever the location or the signed-in user
/// changes. Home paths ask for `afterLogin` / `newFeature` campaigns; any other
/// path asks for `featureOpen` campaigns bound to that path. The repository
/// applies every rule (audience, schedule, frequency, priority), so nothing
/// here knows about campaigns.
class TourCoordinator {
  TourCoordinator(this._repo);

  final InternalOnboardingRepository _repo;
  bool _busy = false;
  String? _lastKey;

  static const _homePaths = {AppRoutes.studentHome, AppRoutes.servantHome};

  /// Forget what was last handled (on logout), so the next login re-checks.
  void reset() => _lastKey = null;

  Future<void> onLocation({
    required BuildContext? Function() context,
    required AppUser? user,
    required String path,
    required String? Function() seasonId,
  }) async {
    if (user == null || _busy) return;
    final isHome = _homePaths.contains(path);
    final key = '${user.id}|${isHome ? 'home' : path}';
    if (key == _lastKey) return;
    _lastKey = key;
    _busy = true;
    try {
      // Let the page settle before covering it.
      await Future<void>.delayed(const Duration(milliseconds: 700));
      final ctx = context();
      if (ctx == null || !ctx.mounted) return;
      final res = await _repo.pending(user, route: isHome ? null : path, seasonId: seasonId());
      final plan = res.valueOrNull;
      if (plan == null || !ctx.mounted) return;
      await _repo.markShown(user, plan.campaign.id);
      if (!ctx.mounted) return;
      final result = await showTourDialog(ctx, plan: plan, onAction: (r) => _open(ctx, r));
      if (result == TourResult.completed) {
        await _repo.markCompleted(user, plan.campaign.id);
      } else {
        await _repo.markSkipped(user, plan.campaign.id);
      }
    } finally {
      _busy = false;
    }
  }

  /// A slide's button: close the tour (it finishes as skipped only if the
  /// user leaves; here we treat opening a feature as completing the step).
  void _open(BuildContext context, String route) {
    Navigator.of(context, rootNavigator: true).maybePop(TourResult.completed);
    // Navigate on the next frame, once the dialog is gone.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) openHomeRoute(context, route);
    });
  }
}
