import 'package:flutter/foundation.dart';

/// Privacy-safe counters and timings. It records *names and durations only*:
/// never ids of people, query text, tokens or response bodies.
class PerfLog {
  PerfLog._();

  static final Map<String, _Stat> _stats = {};
  static bool enabled = !kReleaseMode;

  static void time(String name, Duration d) {
    if (!enabled) return;
    (_stats[name] ??= _Stat()).add(d.inMicroseconds / 1000);
  }

  static void count(String name) {
    if (!enabled) return;
    (_stats[name] ??= _Stat()).add(0);
  }

  /// Runs [job] and records how long it took under [name].
  static Future<T> measure<T>(String name, Future<T> Function() job) async {
    final sw = Stopwatch()..start();
    try {
      return await job();
    } finally {
      time(name, sw.elapsed);
    }
  }

  static Map<String, Map<String, num>> snapshot() => {
        for (final e in _stats.entries) e.key: {'n': e.value.n, 'avgMs': e.value.avg, 'maxMs': e.value.max},
      };

  static void reset() => _stats.clear();
}

class _Stat {
  int n = 0;
  double total = 0;
  double max = 0;
  void add(double ms) {
    n++;
    total += ms;
    if (ms > max) max = ms;
  }

  double get avg => n == 0 ? 0 : total / n;
}
