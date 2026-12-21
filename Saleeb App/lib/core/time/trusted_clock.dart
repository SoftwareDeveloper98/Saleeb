/// The app's notion of "now" for anything that decides eligibility.
///
/// It is the last time reported by the server plus the time elapsed on a
/// **monotonic** timer, so changing the device clock, or the app sleeping in
/// the background, cannot make a campaign start early or last longer.
///
/// In the mock phase there is no server: [syncFromDevice] anchors to the
/// device clock once (documented limitation). In production call [sync] with
/// the `serverTime` returned by the API (or an HTTP `Date` header) on start,
/// on resume and with every campaign response.
class TrustedClock {
  TrustedClock({DateTime Function()? deviceNow, Duration Function()? monotonic})
    : _deviceNow = deviceNow ?? DateTime.now,
      _mono = monotonic ?? _stopwatchMono() {
    syncFromDevice();
  }

  final DateTime Function() _deviceNow;
  final Duration Function() _mono;
  late DateTime _anchor;
  late Duration _anchorMono;

  static Duration Function() _stopwatchMono() {
    final sw = Stopwatch()..start();
    return () => sw.elapsed;
  }

  /// Current trusted instant (UTC).
  DateTime now() => _anchor.add(_mono() - _anchorMono);

  /// Re-anchors to a server-reported instant.
  void sync(DateTime serverTime) {
    _anchor = serverTime.toUtc();
    _anchorMono = _mono();
  }

  void syncFromDevice() => sync(_deviceNow());

  /// How far the device clock is from the trusted clock (positive = device
  /// ahead). Show a warning / re-sync when this grows large.
  Duration get deviceSkew => _deviceNow().toUtc().difference(now());

  bool get deviceClockSuspicious => deviceSkew.abs() > const Duration(minutes: 2);
}
