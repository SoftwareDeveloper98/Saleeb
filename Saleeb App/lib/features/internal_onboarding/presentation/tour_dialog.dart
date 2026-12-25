import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/features/home_config/presentation/home_presets.dart';
import 'package:saleeb_app/features/internal_onboarding/domain/tour_models.dart';

enum TourResult { completed, skipped }

/// Shows an in-app tour and returns how it ended. [arabic] forces a language
/// (admin preview); `null` follows the app locale. [onAction] opens a slide's
/// button route (the real app navigates; the preview ignores it).
Future<TourResult> showTourDialog(
  BuildContext context, {
  required TourPlan plan,
  bool? arabic,
  void Function(String route)? onAction,
}) async {
  final r = await showGeneralDialog<TourResult>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'tour',
    barrierColor: AppColors.black54,
    transitionDuration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 220),
    pageBuilder: (ctx, _, _) => SafeArea(
      child: Center(child: TourDialog(plan: plan, arabic: arabic, onAction: onAction)),
    ),
    transitionBuilder: (ctx, a, _, child) => FadeTransition(opacity: a, child: child),
  );
  return r ?? TourResult.skipped;
}

class TourDialog extends StatefulWidget {
  const TourDialog({required this.plan, this.arabic, this.onAction, super.key});

  final TourPlan plan;
  final bool? arabic;
  final void Function(String route)? onAction;

  @override
  State<TourDialog> createState() => _TourDialogState();
}

class _TourDialogState extends State<TourDialog> {
  final _controller = PageController();
  int _i = 0;

  List<TourSlide> get _slides => widget.plan.slides;
  bool get _last => _i >= _slides.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _go(int i) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpToPage(i);
    } else {
      _controller.animateToPage(i, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = widget.arabic ?? context.isArabic;
    final canSkip = widget.plan.campaign.canSkip;
    final labels = (next: ar ? 'التالي' : 'Next', back: ar ? 'السابق' : 'Back', done: ar ? 'تم' : 'Done', skip: ar ? 'تخطي' : 'Skip');
    return Directionality(
      textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: 440,
          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width - 32, maxHeight: MediaQuery.sizeOf(context).height - 48),
          decoration: BoxDecoration(color: AppColors.ivory, borderRadius: BorderRadius.circular(24), border: Border.all(color: AppColors.gold.withValues(alpha: 0.5))),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(child: Text(widget.plan.campaign.name(ar), style: AppText.caption, overflow: TextOverflow.ellipsis)),
                  if (canSkip) TextButton(onPressed: () => Navigator.pop(context, TourResult.skipped), child: Text(labels.skip)),
                ],
              ),
              Flexible(
                child: SizedBox(
                  height: 360,
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: _slides.length,
                    onPageChanged: (i) => setState(() => _i = i),
                    itemBuilder: (context, i) => _SlideView(slide: _slides[i], arabic: ar, active: i == _i, onAction: widget.onAction == null ? null : (r) => widget.onAction!(r)),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var d = 0; d < _slides.length; d++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: d == _i ? 18 : 7,
                      height: 7,
                      decoration: BoxDecoration(color: d == _i ? AppColors.wine : AppColors.wine.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(8)),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  if (_i > 0) Expanded(child: SecondaryButton(label: labels.back, onPressed: () => _go(_i - 1))) else const Spacer(),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PrimaryButton(label: _last ? labels.done : labels.next, dense: true, onPressed: _last ? () => Navigator.pop(context, TourResult.completed) : () => _go(_i + 1)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlideView extends StatelessWidget {
  const _SlideView({required this.slide, required this.arabic, required this.active, this.onAction});

  final TourSlide slide;
  final bool arabic;
  final bool active;
  final void Function(String route)? onAction;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final illustrationScale = textScale > 1 ? 1 / textScale : 1.0;
    final anim = reduce ? 'none' : slide.animation;
    final Widget body = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (slide.image != null && slide.image!.isNotEmpty)
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: AppImage(
              slide.image!,
              height: 170 * illustrationScale,
              width: double.infinity,
            ),
          )
        else
          Container(
            width: 110 * illustrationScale,
            height: 110 * illustrationScale,
            decoration: BoxDecoration(color: AppColors.wine.withValues(alpha: 0.1), shape: BoxShape.circle),
            child: Icon(
              homeIcon(slide.icon, Icons.auto_awesome_outlined),
              size: 54 * illustrationScale,
              color: AppColors.wine,
            ),
          ),
        const SizedBox(height: 18),
        Text(slide.title(arabic), style: AppText.h2, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Flexible(child: SingleChildScrollView(child: Text(slide.body(arabic), style: AppText.body, textAlign: TextAlign.center))),
        if (slide.actionRoute != null && slide.actionLabel(arabic).isNotEmpty) ...[
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onAction == null ? null : () => onAction!(slide.actionRoute!), child: Text(slide.actionLabel(arabic))),
        ],
      ],
    );
    if (anim == 'none') return body;
    return TweenAnimationBuilder<double>(
      key: ValueKey('${slide.id}-$active'),
      tween: Tween(begin: active ? 0 : 1, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOut,
      builder: (context, t, child) => switch (anim) {
        'slide' => Opacity(opacity: t, child: Transform.translate(offset: Offset(0, (1 - t) * 24), child: child)),
        'scale' => Opacity(opacity: t, child: Transform.scale(scale: 0.85 + 0.15 * t, child: child)),
        _ => Opacity(opacity: t, child: child),
      },
      child: body,
    );
  }
}
