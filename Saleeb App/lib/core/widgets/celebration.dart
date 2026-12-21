import 'dart:math' as math;

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';

/// Plays a one-shot confetti burst from the top-center when built.
/// Use it only for meaningful successes (attendance recorded, reward redeemed).
class CelebrationLayer extends StatefulWidget {
  const CelebrationLayer({super.key});

  @override
  State<CelebrationLayer> createState() => _CelebrationLayerState();
}

class _CelebrationLayerState extends State<CelebrationLayer> {
  late final ConfettiController _controller = ConfettiController(
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void initState() {
    super.initState();
    _controller.play();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConfettiWidget(
          confettiController: _controller,
          blastDirection: math.pi / 2,
          blastDirectionality: BlastDirectionality.explosive,
          emissionFrequency: 0.06,
          numberOfParticles: 18,
          maxBlastForce: 22,
          minBlastForce: 8,
          gravity: 0.25,
          colors: [
            AppColors.gold,
            AppColors.wine,
            AppColors.purple,
            AppColors.goldLight,
            AppColors.success,
          ],
        ),
      ),
    );
  }
}
