import 'dart:async';

import 'package:saleeb_app/features/hot_campaigns/domain/hot_campaign_repository.dart';

/// Simulates the backend job that sends campaign notifications while the
/// app is running (the mock has no server). Runs [HotCampaignRepository.dispatchDue]
/// every 30 seconds; duplicates are impossible because the repository
/// remembers what it already sent per run. In production this is a server
/// scheduler + push provider and this class is not used.
class HotCampaignScheduler {
  HotCampaignScheduler(this._repo);

  final HotCampaignRepository _repo;
  Timer? _timer;

  void start() {
    _timer?.cancel();
    _repo.dispatchDue();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _repo.dispatchDue());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }
}
