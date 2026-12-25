import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/utils/arabic.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/scanner_cubit.dart';

/// Real camera QR scanner (mobile_scanner) with the Saleeb scanning frame.
class ScannerPage extends StatefulWidget {
  const ScannerPage({super.key});

  @override
  State<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<ScannerPage>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  final MobileScannerController _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );

  late final AnimationController _line = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat(reverse: true);

  bool _showingResult = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_controller.value.hasCameraPermission || _showingResult) return;
    switch (state) {
      case AppLifecycleState.resumed:
        unawaited(_controller.start());
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        unawaited(_controller.stop());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _line.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    final raw = capture.barcodes
        .map((b) => b.rawValue)
        .whereType<String>()
        .firstOrNull;
    if (raw != null) context.read<ScannerCubit>().onDetected(raw);
  }

  Future<void> _showResult(ScannerState state) async {
    if (_showingResult || state.outcome == null) return;
    _showingResult = true;
    await _controller.stop();
    if (!mounted) return;
    final scanAgain = await context.push<bool>(
      AppRoutes.scanResult,
      extra: state.outcome,
    );
    _showingResult = false;
    if (!mounted) return;
    if (scanAgain ?? false) {
      context.read<ScannerCubit>().resume();
      await _controller.start();
    } else {
      context.pop();
    }
  }


  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final frame = (size.width * 0.68).clamp(220.0, 300.0);
    final frameRect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.42),
      width: frame,
      height: frame,
    );

    return BlocListener<ScannerCubit, ScannerState>(
      listenWhen: (p, c) => c.phase == ScannerPhase.done,
      listener: (context, state) => _showResult(state),
      child: Scaffold(
        backgroundColor: AppColors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            MobileScanner(controller: _controller, onDetect: _onDetect),
            // Camera status: permission / hardware errors.
            ValueListenableBuilder<MobileScannerState>(
              valueListenable: _controller,
              builder: (context, value, _) {
                final error = value.error;
                if (error == null) return const SizedBox.shrink();
                return _CameraError(
                  error: error,
                  onRetry: () => unawaited(_controller.start()),
                );
              },
            ),
            IgnorePointer(
              child: CustomPaint(painter: _ScannerOverlayPainter(frameRect)),
            ),
            // Animated scan line
            AnimatedBuilder(
              animation: _line,
              builder: (_, _) => Positioned(
                left: frameRect.left + 14,
                top: frameRect.top + 10 + (frame - 20) * _line.value,
                width: frame - 28,
                child: IgnorePointer(
                  child: Container(
                    height: 3,
                    decoration: BoxDecoration(
                      color: AppColors.gold,
                      borderRadius: BorderRadius.circular(3),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.gold.withValues(alpha: 0.8),
                          blurRadius: 12,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    _RoundButton(
                      icon: Icons.arrow_back_rounded,
                      onTap: () => context.pop(),
                    ),
                    const Spacer(),
                    BlocBuilder<ScannerCubit, ScannerState>(
                      buildWhen: (p, c) => p.scanned != c.scanned,
                      builder: (_, state) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.black54,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          context.t('attendance.scan.count', {'n': ar(state.scanned)}),
                          style: AppText.chip.copyWith(color: AppColors.white),
                        ),
                      ),
                    ),
                    const Spacer(),
                    ValueListenableBuilder<MobileScannerState>(
                      valueListenable: _controller,
                      builder: (_, value, _) => _RoundButton(
                        icon: value.torchState == TorchState.on
                            ? Icons.flash_on_rounded
                            : Icons.flash_off_rounded,
                        onTap: () => unawaited(_controller.toggleTorch()),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 24,
              right: 24,
              top: frameRect.bottom + 22,
              child: Column(
                children: [
                  Text(
                    context.t('attendance.scan.hint'),
                    style: AppText.h2.copyWith(color: AppColors.white),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.t('attendance.scan.auto'),
                    style: AppText.bodyMuted.copyWith(color: AppColors.white70),
                  ),
                ],
              ),
            ),
            BlocBuilder<ScannerCubit, ScannerState>(
              buildWhen: (p, c) => p.phase != c.phase,
              builder: (context, state) {
                if (state.phase != ScannerPhase.validating) {
                  return const SizedBox.shrink();
                }
                return Container(
                  color: AppColors.black54,
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: AppColors.gold),
                      const SizedBox(height: 14),
                      Text(
                        context.t('attendance.scan.verifying'),
                        style: AppText.h3.copyWith(color: AppColors.white),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.black54,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: DirectionalIcon(icon, color: AppColors.white),
        ),
      ),
    );
  }
}

class _CameraError extends StatelessWidget {
  const _CameraError({required this.error, required this.onRetry});

  final MobileScannerException error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final denied = error.errorCode == MobileScannerErrorCode.permissionDenied;
    final unsupported = error.errorCode == MobileScannerErrorCode.unsupported;
    final title = denied
        ? context.t('attendance.scan.needPermission')
        : unsupported
        ? context.t('attendance.scan.unavailable')
        : context.t('attendance.scan.cantStart');
    final message = denied
        ? context.t('attendance.scan.permissionBody')
        : unsupported
        ? context.t('attendance.scan.unavailableBody')
        : context.t('attendance.scan.cantStartBody');
    return Container(
      color: AppColors.purple,
      padding: const EdgeInsets.all(32),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            denied
                ? Icons.no_photography_outlined
                : Icons.videocam_off_outlined,
            color: AppColors.gold,
            size: 64,
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: AppText.h1.copyWith(color: AppColors.white),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: AppText.body.copyWith(color: AppColors.white70),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          if (!unsupported)
            PrimaryButton(
              label: context.t('attendance.scan.retry'),
              gold: true,
              dense: true,
              onPressed: onRetry,
            ),
        ],
      ),
    );
  }
}

class _ScannerOverlayPainter extends CustomPainter {
  const _ScannerOverlayPainter(this.frame);

  final Rect frame;

  @override
  void paint(Canvas canvas, Size size) {
    final hole = RRect.fromRectAndRadius(frame, const Radius.circular(28));
    final overlay = Path.combine(
      PathOperation.difference,
      Path()..addRect(Offset.zero & size),
      Path()..addRRect(hole),
    );
    canvas.drawPath(
      overlay,
      Paint()..color = AppColors.black.withValues(alpha: 0.6),
    );

    final stroke = Paint()
      ..color = AppColors.gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    const len = 38.0;
    final r = frame;
    // Corner brackets
    for (final corner in [
      [r.topLeft, const Offset(1, 0), const Offset(0, 1)],
      [r.topRight, const Offset(-1, 0), const Offset(0, 1)],
      [r.bottomLeft, const Offset(1, 0), const Offset(0, -1)],
      [r.bottomRight, const Offset(-1, 0), const Offset(0, -1)],
    ]) {
      final p = corner[0];
      final h = corner[1];
      final v = corner[2];
      canvas.drawLine(p, p + h * len, stroke);
      canvas.drawLine(p, p + v * len, stroke);
    }
  }

  @override
  bool shouldRepaint(covariant _ScannerOverlayPainter old) =>
      old.frame != frame;
}
