import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_assets.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_background.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/features/home_config/presentation/home_presets.dart';
import 'package:saleeb_app/features/onboarding/domain/onboarding_config.dart';

/// The onboarding pager. Used by the real onboarding page and by the admin
/// preview, so what the admin previews is what users get.
class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({required this.pages, required this.settings, required this.onFinish, this.arabic, this.onIndexChanged, super.key});

  final List<OnboardingPageConfig> pages;
  final OnboardingSettings settings;

  /// Called by "Skip" and by the last page's button.
  final VoidCallback onFinish;

  /// Forces the language (preview). `null` follows the app locale.
  final bool? arabic;
  final ValueChanged<int>? onIndexChanged;

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  final _controller = PageController();
  int _index = 0;

  @override
  void didUpdateWidget(OnboardingFlow old) {
    super.didUpdateWidget(old);
    if (_index >= widget.pages.length) {
      _index = widget.pages.isEmpty ? 0 : widget.pages.length - 1;
      if (_controller.hasClients) _controller.jumpToPage(_index);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _last => _index >= widget.pages.length - 1;

  void _go(int i) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce) {
      _controller.jumpToPage(i);
    } else {
      _controller.animateToPage(i, duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = widget.arabic ?? context.isArabic;
    final st = widget.settings;
    String label(String custom, String key) => custom.isNotEmpty ? custom : context.t(key);
    final pages = widget.pages;
    if (pages.isEmpty) return const SizedBox.shrink();
    final current = pages[_index.clamp(0, pages.length - 1)];
    final onDark = current.layout == 'fullImage' || (current.background != null && Color(current.background!).computeLuminance() < 0.4);
    final chrome = onDark ? AppColors.white : AppColors.wine;
    return Directionality(
      textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
      child: Column(
        children: [
          SizedBox(
            height: 48,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: st.skipVisible && !_last ? TextButton(onPressed: widget.onFinish, child: Text(label(st.skip(ar), 'onb.skip'), style: AppText.h3.copyWith(color: chrome))) : null,
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: _controller,
              itemCount: pages.length,
              onPageChanged: (i) {
                setState(() => _index = i);
                widget.onIndexChanged?.call(i);
              },
              itemBuilder: (_, i) => _OnboardingPage(page: pages[i], ar: ar, active: i == _index),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < pages.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: i == _index ? 26 : 9,
                  height: 9,
                  decoration: BoxDecoration(color: i == _index ? chrome : chrome.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(6)),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(32, 20, 32, 24),
            child: Row(
              children: [
                if (st.showPrevious && _index > 0) ...[
                  Expanded(flex: 2, child: SecondaryButton(label: label(st.prev(ar), 'onb.prev'), onPressed: () => _go(_index - 1))),
                  const SizedBox(width: 12),
                ],
                Expanded(flex: 3, child: PrimaryButton(label: _last ? label(st.start(ar), 'onb.start') : label(st.next(ar), 'onb.next'), onPressed: _last ? widget.onFinish : () => _go(_index + 1))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({required this.page, required this.ar, required this.active});

  final OnboardingPageConfig page;
  final bool ar;
  final bool active;

  CrossAxisAlignment get _cross => switch (page.align) {
    'start' => CrossAxisAlignment.start,
    'end' => CrossAxisAlignment.end,
    _ => CrossAxisAlignment.center,
  };

  TextAlign get _text => switch (page.align) {
    'start' => TextAlign.start,
    'end' => TextAlign.end,
    _ => TextAlign.center,
  };

  @override
  Widget build(BuildContext context) {
    final bg = page.background == null ? null : Color(page.background!);
    final full = page.layout == 'fullImage';
    final dark = full || (bg != null && bg.computeLuminance() < 0.4);
    final titleColor = dark ? AppColors.white : null;
    final subColor = dark ? AppColors.white.withValues(alpha: 0.9) : null;

    final texts = Column(
      crossAxisAlignment: _cross,
      children: [
        Text(page.title(ar), style: AppText.h1.copyWith(color: titleColor), textAlign: _text),
        const SizedBox(height: 10),
        Text(page.subtitle(ar), style: AppText.bodyMuted.copyWith(fontSize: 15, color: subColor), textAlign: _text),
      ],
    );
    final image = page.image == null
        ? const SizedBox.shrink()
        : ClipRRect(borderRadius: BorderRadius.circular(28), child: AppImage(page.image!, width: double.infinity, height: 260));
    final logo = Image.asset(AppAssets.icon, height: 44, errorBuilder: (_, _, _) => const SizedBox(height: 44));

    final Widget body;
    switch (page.layout) {
      case 'fullImage':
        body = Stack(
          fit: StackFit.expand,
          children: [
            if (page.image != null) AppImage(page.image!) else Container(color: bg ?? AppColors.wine),
            Container(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AppColors.black.withValues(alpha: 0.25), AppColors.black.withValues(alpha: 0.7)]))),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: Column(children: [logo, const Spacer(), texts]),
            ),
          ],
        );
      case 'imageBottom':
        body = Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: _cross, children: [logo, const SizedBox(height: 20), texts, const SizedBox(height: 24), image]),
        );
      case 'textOnly':
        body = Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: _cross,
            children: [
              logo,
              const SizedBox(height: 24),
              CircleAvatar(radius: 48, backgroundColor: (dark ? AppColors.white : AppColors.wine).withValues(alpha: 0.12), child: Icon(homeIcon(page.icon, Icons.auto_awesome_outlined), size: 48, color: dark ? AppColors.white : AppColors.wine)),
              const SizedBox(height: 24),
              texts,
            ],
          ),
        );
      default:
        body = Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: _cross, children: [logo, const SizedBox(height: 16), image, const SizedBox(height: 24), texts]),
        );
    }
    return Semantics(
      container: true,
      label: page.title(ar),
      child: Container(
        color: full ? null : bg,
        child: _Animated(kind: page.animation, active: active, child: body),
      ),
    );
  }
}

class _Animated extends StatelessWidget {
  const _Animated({required this.kind, required this.active, required this.child});

  final String kind;
  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Reduced motion: show the page at once.
    if (kind == 'none' || MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      key: ValueKey(active),
      tween: Tween(begin: active ? 0 : 1, end: 1),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      builder: (context, t, c) => Opacity(
        opacity: kind == 'fade' || kind == 'slide' ? t : 1,
        child: switch (kind) {
          'slide' => Transform.translate(offset: Offset(0, (1 - t) * 24), child: c),
          'scale' => Transform.scale(scale: 0.92 + 0.08 * t, child: c),
          _ => c,
        },
      ),
      child: child,
    );
  }
}

/// Frame used by the page itself: themed background + safe area.
class OnboardingScaffold extends StatelessWidget {
  const OnboardingScaffold({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(backgroundColor: AppColors.cream, body: AppBackground(child: SafeArea(child: child)));
}
