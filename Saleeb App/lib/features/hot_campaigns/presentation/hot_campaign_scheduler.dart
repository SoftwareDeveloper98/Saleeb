import 'package:saleeb_app/core/performance/lifecycle_timer.dart';
import 'package:saleeb_app/features/hot_campaigns/domain/hot_campaign_repository.dart';

/// Runs the server-equivalent notification dispatch while the app is open.
/// The remote implementation is a no-op because the backend worker sends
/// notifications; keeping the hook and timer lifecycle-aware preserves the
/// contract for alternative repositories. Polling pauses in the background
/// and resumes with an immediate catch-up dispatch.
class HotCampaignScheduler {
  HotCampaignScheduler(this._repo);

  final HotCampaignRepository _repo;
  LifecyclePeriodicTimer? _timer;

  void start() {
    _timer?.dispose();
    _repo.dispatchDue();
    _timer = LifecyclePeriodicTimer(
      interval: const Duration(seconds: 60),
      skipWhileBusy: true,
      onTick: _repo.dispatchDue,
    );
  }

  void stop() {
    _timer?.dispose();
    _timer = null;
  }
}
