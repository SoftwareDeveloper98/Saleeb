import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/core/performance/lifecycle_timer.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/hot_campaigns/domain/hot_campaign_models.dart';
import 'package:saleeb_app/features/hot_campaigns/domain/hot_campaign_repository.dart';

class HotCampaignState {
  const HotCampaignState({this.floating = const HotFloating(), this.loaded = false});

  final HotFloating floating;
  final bool loaded;
}

/// Keeps the Home Screen's floating widget in step with the campaigns.
///
/// It never polls for state changes: it asks the repository when the next
/// change happens (a campaign starting or ending, a teaser, a linger expiring)
/// and wakes up at exactly that trusted instant. It also reloads when the
/// campaign configuration changes, when the app returns to the foreground
/// ([refresh]) and on a slow safety interval for changes made elsewhere
/// (another admin, another device).
class HotCampaignCubit extends Cubit<HotCampaignState> {
  HotCampaignCubit(this._repo, this._user) : super(const HotCampaignState()) {
    _repo.changes.addListener(_onChanged);
  }

  final HotCampaignRepository _repo;
  final AppUser _user;
  Timer? _wake;
  LifecyclePeriodicTimer? _safety;
  final _impressed = <String>{};

  static const safetyRefresh = Duration(seconds: 90);
  static const _maxWake = Duration(hours: 6);

  DateTime now() => _repo.now();

  void _onChanged() => refresh();

  Future<void> start() async {
    await refresh();
    _safety?.dispose();
    _safety = LifecyclePeriodicTimer(
      interval: safetyRefresh,
      skipWhileBusy: true,
      tickOnResume: false,
      onTick: refresh,
    );
  }

  Future<void> refresh() async {
    if (isClosed) return;
    final r = await _repo.floatingFor(_user);
    if (isClosed) return;
    switch (r) {
      case Ok<HotFloating>(:final value):
        emit(HotCampaignState(floating: value, loaded: true));
        _scheduleWake(value.nextChange);
        _trackImpression(value.active);
        await _repo.dispatchDue();
      case Err<HotFloating>():
        emit(HotCampaignState(floating: const HotFloating(), loaded: true));
        _scheduleWake(null);
    }
  }

  /// Sleeps until the exact next boundary (plus a few ms so the clock is
  /// definitely past it), then recomputes. Never longer than [_maxWake].
  void _scheduleWake(DateTime? at) {
    _wake?.cancel();
    if (at == null) return;
    var wait = at.difference(_repo.now()) + const Duration(milliseconds: 30);
    if (wait.isNegative) wait = const Duration(milliseconds: 30);
    if (wait > _maxWake) wait = _maxWake;
    _wake = Timer(wait, refresh);
  }

  void _trackImpression(HotCampaignView? v) {
    if (v == null || v.window == null) return;
    final key = '${v.campaign.id}|${v.window!.start.toIso8601String()}';
    if (_impressed.add(key)) _repo.track(_user, v.campaign.id, HotEvent.impression);
  }

  Future<void> clicked(HotCampaignView v) => _repo.track(_user, v.campaign.id, HotEvent.click);

  @override
  Future<void> close() {
    _repo.changes.removeListener(_onChanged);
    _wake?.cancel();
    _safety?.dispose();
    return super.close();
  }
}
