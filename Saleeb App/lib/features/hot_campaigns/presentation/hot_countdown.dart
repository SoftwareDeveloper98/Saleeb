import 'dart:async';

import 'package:flutter/material.dart';
import 'package:saleeb_app/features/hot_campaigns/domain/hot_campaign_engine.dart';

/// Counts down to [target] using the trusted clock ([now]), not by counting
/// its own ticks, so backgrounding or a slow frame cannot make it drift. It
/// only displays: [onDone] is a hint to re-check the campaign, and the
/// repository decides whether anything is still valid.
///
/// With `countUp: false` it shows time left until [target]; the label uses
/// floor seconds (`00:59` on the first second of a one-minute run).
class HotCountdown extends StatefulWidget {
  const HotCountdown({required this.target, required this.now, this.style, this.onDone, super.key});

  final DateTime target;
  final DateTime Function() now;
  final TextStyle? style;
  final VoidCallback? onDone;

  @override
  State<HotCountdown> createState() => _HotCountdownState();
}

class _HotCountdownState extends State<HotCountdown> {
  Timer? _timer;
  bool _doneFired = false;

  Duration get _left => widget.target.difference(widget.now());

  @override
  void initState() {
    super.initState();
    _arm();
  }

  @override
  void didUpdateWidget(HotCountdown old) {
    super.didUpdateWidget(old);
    if (old.target != widget.target) {
      _doneFired = false;
      _arm();
    }
  }

  /// Wakes at the next whole-second boundary of the remaining time, so the
  /// label changes exactly when a second elapses (one timer, no polling).
  void _arm() {
    _timer?.cancel();
    final left = _left;
    if (left <= Duration.zero) {
      _finish();
      return;
    }
    final ms = left.inMilliseconds % 1000;
    _timer = Timer(Duration(milliseconds: ms == 0 ? 1000 : ms + 1), () {
      if (!mounted) return;
      setState(() {});
      _arm();
    });
  }

  void _finish() {
    if (_doneFired) return;
    _doneFired = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onDone?.call();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Text(
    HotCampaignEngine.formatRemaining(_left),
    style: (widget.style ?? const TextStyle()).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
    textDirection: TextDirection.ltr,
    semanticsLabel: HotCampaignEngine.formatRemaining(_left),
  );
}
