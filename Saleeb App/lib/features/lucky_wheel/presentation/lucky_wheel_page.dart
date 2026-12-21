import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/core/auth/rbac.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/features/dashboard/presentation/dash_modules.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_models.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_snack.dart';
import 'package:saleeb_app/core/widgets/celebration.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/features/community/presentation/widgets/post_widgets.dart';
import 'package:saleeb_app/features/hot_campaigns/domain/hot_campaign_models.dart';
import 'package:saleeb_app/features/hot_campaigns/presentation/hot_campaign_banner.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/family_wheel_core.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_engine.dart';
import 'package:saleeb_app/features/lucky_wheel/presentation/admin/lw_routes.dart';
import 'package:saleeb_app/features/lucky_wheel/presentation/my_wheel_history.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_repository.dart';
import 'package:saleeb_app/features/lucky_wheel/presentation/wheel_cubit.dart';
import 'package:saleeb_app/features/lucky_wheel/presentation/wheel_icons.dart';
import 'package:saleeb_app/features/lucky_wheel/presentation/wheel_skin.dart';
import 'package:saleeb_app/features/lucky_wheel/presentation/wheel_view.dart';
import 'package:saleeb_app/features/seasons/presentation/season_cubit.dart';
import 'package:saleeb_app/features/seasons/presentation/season_effects.dart';

/// Localised text of a wheel / prize.
String wheelText(BuildContext c, String ar, String en) => c.isArabic ? (ar.isEmpty ? en : ar) : (en.isEmpty ? ar : en);

/// Student wheel screen.
class LuckyWheelPage extends StatelessWidget {
  const LuckyWheelPage({this.hotCampaignId, super.key});

  /// Opens the page on a Hot Campaign's wheel (`/shared/spin?hot=<id>`).
  final String? hotCampaignId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => WheelCubit(sl<WheelRepository>(), context.me, manager: !context.me.isStudent && Rbac.has(context.me, Permission.manageWheel))
      ..load(select: hotCampaignId == null || hotCampaignId!.isEmpty ? null : hotWheelId(hotCampaignId!)),
    child: const _WheelScaffold(),
  );
}

class _WheelScaffold extends StatefulWidget {
  const _WheelScaffold();

  @override
  State<_WheelScaffold> createState() => _WheelScaffoldState();
}

class _WheelScaffoldState extends State<_WheelScaffold> with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(vsync: this);
  Animation<double> _turn = const AlwaysStoppedAnimation(0);
  double _rest = 0;
  bool _spinning = false;
  bool _celebrate = false;
  bool _buying = false;

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  String _reason(BuildContext c, Eligibility e) {
    var msg = c.t(e.reasonKey ?? 'state.errorMsg', {for (final a in e.args.entries) a.key: a.value});
    if (e.nextAt != null) msg = '$msg ${c.t('wheel.nextAt', {'time': '${c.l10n.dayMonth(e.nextAt!)} ${c.l10n.time(e.nextAt!)}'})}';
    return msg;
  }

  Future<void> _spin(BuildContext context, WheelStatus st, WheelSkin skin) async {
    if (_spinning) return; // a second tap while spinning is ignored
    final cubit = context.read<WheelCubit>();
    final user = context.me;
    final reduce = MediaQuery.disableAnimationsOf(context);
    setState(() {
      _spinning = true;
      _celebrate = false;
    });
    // 1. The service decides the prize (and records it) BEFORE any animation.
    //    A manager's spin is a local test with the same selection logic and is
    //    never recorded.
    final int index;
    final WheelPrize prize;
    if (cubit.state.manager) {
      final d = WheelEngine.draw(st.wheel, DateTime.now(), math.Random().nextDouble);
      if (d == null) {
        setState(() => _spinning = false);
        showAppSnack(context, context.t('wheel.err.noPrizes'), error: true);
        return;
      }
      index = d.segmentIndex;
      prize = d.prize;
    } else {
      final key = '${user.id}-${DateTime.now().microsecondsSinceEpoch}';
      final res = await cubit.repo.spin(user, st.wheel.id, key);
      if (!mounted || !context.mounted) return;
      if (res case Err<SpinOutcome>(:final failure)) {
        setState(() => _spinning = false);
        if (failure is ValidationFailure) {
          showAppSnack(context, context.t(failure.message), error: true);
        } else {
          showFailure(context, failure);
        }
        await cubit.refreshStatus();
        return;
      }
      final out = (res as Ok<SpinOutcome>).value;
      index = out.segmentIndex;
      prize = out.prize;
    }
    // 2. The animation lands on the segment the service chose.
    final count = st.wheel.segments.length;
    final style = skin.style;
    final full = 2 * math.pi;
    final jitter = (math.Random().nextDouble() - 0.5) * 0.6;
    var target = (_rest / full).floorToDouble() * full +
        WheelEngine.targetAngle(index: index, count: count, rotations: reduce ? 1 : style.rotations, jitter: jitter);
    if (target <= _rest) target += full;
    _anim.duration = reduce ? const Duration(milliseconds: 500) : Duration(milliseconds: (style.spinSeconds * 1000).round());
    _turn = Tween<double>(begin: _rest, end: target).animate(CurvedAnimation(parent: _anim, curve: Curves.easeOutQuart));
    _anim.reset();
    await _anim.forward();
    if (!mounted || !context.mounted) return;
    _rest = target;
    if (style.sound) SystemSound.play(SystemSoundType.click);
    setState(() {
      _spinning = false;
      _celebrate = prize.isTryAgain ? false : (style.confetti && !reduce);
    });
    await _showResult(context, prize, skin, test: cubit.state.manager);
    if (mounted && !cubit.state.manager) await cubit.load(select: st.wheel.id);
  }

  /// Buys ONE extra spin with points. One idempotency key per confirmed tap:
  /// a retried request can never charge twice.
  Future<void> _buy(BuildContext context, WheelStatus st) async {
    if (_buying || _spinning) return;
    final cubit = context.read<WheelCubit>();
    final user = context.me;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.t('lw.buy.title')),
        content: Text(ctx.t('lw.buy.body', {'cost': st.extraCost, 'balance': st.balance})),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.t('common.cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.t('lw.buy.confirm', {'cost': st.extraCost}))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _buying = true);
    final key = 'buy-${user.id}-${DateTime.now().microsecondsSinceEpoch}';
    final res = await cubit.repo.buyExtraSpin(user, st.wheel.id, key);
    if (!mounted || !context.mounted) return;
    setState(() => _buying = false);
    if (res case Err<ExtraSpin>(:final failure)) {
      if (failure is ValidationFailure) {
        showAppSnack(context, context.t(failure.message), error: true);
      } else {
        showFailure(context, failure);
      }
    } else {
      showAppSnack(context, context.t('lw.buy.done'));
    }
    await cubit.refreshStatus();
  }

  Widget _allowance(BuildContext context, WheelStatus st) {
    final a = st.allowance;
    if (a == null) return const SizedBox.shrink();
    final next = a.nextFreeAt;
    return SaleebCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(st.mode == WheelMode.hot ? Icons.local_fire_department : Icons.casino_outlined, color: AppColors.wine),
              const SizedBox(width: 8),
              Expanded(child: Text(context.t('lw.left', {'n': a.total}), style: AppText.h3)),
            ],
          ),
          const SizedBox(height: 4),
          Text(context.t('lw.leftDetail', {'free': a.freeLeft, 'total': a.freeTotal, 'extra': a.extraLeft}), style: AppText.caption),
          if (next != null) Text(context.t('lw.nextFree', {'time': '${context.l10n.dayMonth(next.toLocal())} ${context.l10n.time(next.toLocal())}'}), style: AppText.caption),
          if (st.config != null && st.config!.points.allows(st.mode)) Text(context.t('lw.balance', {'n': st.balance}), style: AppText.caption),
        ],
      ),
    );
  }

  Widget _buyButton(BuildContext context, WheelStatus st, bool manager) {
    final cfg = st.config;
    if (manager || cfg == null || !cfg.points.allows(st.mode)) return const SizedBox.shrink();
    final block = st.buyBlock;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        children: [
          SecondaryButton(
            icon: Icons.toll_outlined,
            label: context.t('lw.buy.button', {'cost': st.extraCost}),
            onPressed: block == null && !_spinning && !_buying ? () => _buy(context, st) : null,
          ),
          if (block != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(context.t(block), style: AppText.caption, textAlign: TextAlign.center)),
        ],
      ),
    );
  }

  Future<void> _showResult(BuildContext context, WheelPrize p, WheelSkin skin, {bool test = false}) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(wheelIcon(p.icon), color: AppColors.wine, size: 30),
            const SizedBox(width: 8),
            Expanded(child: Text(p.isTryAgain ? ctx.t('wheel.tryAgain') : ctx.t('wheel.youWon'))),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(wheelText(ctx, p.nameAr, p.nameEn), style: AppText.h2),
            if (wheelText(ctx, p.descriptionAr, p.descriptionEn).isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(wheelText(ctx, p.descriptionAr, p.descriptionEn)),
            ],
            if (p.autoCredit && p.value > 0) ...[
              const SizedBox(height: 8),
              Text(ctx.t('wheel.credited', {'n': p.value}), style: AppText.body.copyWith(color: AppColors.wine)),
            ],
            if (!p.autoCredit && !p.isTryAgain) ...[
              const SizedBox(height: 8),
              Text(ctx.t('wheel.howToCollect'), style: AppText.h3),
              Text(wheelText(ctx, p.instructionsAr, p.instructionsEn).isEmpty ? ctx.t('wheel.collectDefault') : wheelText(ctx, p.instructionsAr, p.instructionsEn)),
            ],
            if (test) Padding(padding: const EdgeInsets.only(top: 8), child: Text(ctx.t('wheel.a.testNotRecorded'), style: AppText.caption)),
            if (p.expiresAt != null) Text(ctx.t('wheel.expires', {'date': ctx.l10n.dayMonth(p.expiresAt!)}), style: AppText.caption),
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.t('common.ok')))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SaleebPage(
      title: context.t('wheel.title'),
      onBack: context.backOrHome,
      child: BlocBuilder<WheelCubit, WheelState>(
        builder: (context, s) {
          if (s.load == WheelLoad.loading && s.status == null) {
            return const Padding(padding: EdgeInsets.all(16), child: Column(children: [SkeletonBox(height: 300, radius: 150), SizedBox(height: 12), SkeletonBox(height: 56, radius: 22)]));
          }
          if (s.load == WheelLoad.error) {
            return failureView0(context, s.failure, () => context.read<WheelCubit>().load());
          }
          if (s.manager && s.wheels.isEmpty) {
            return _Message(
              icon: Icons.casino_outlined,
              title: context.t('wheel.noWheel'),
              body: context.t('wheel.a.noWheelsAdmin'),
              action: PrimaryButton(icon: Icons.add, label: context.t('wheel.a.manage'), onPressed: () => context.go(DashRoutes.wheel)),
            );
          }
          if (!s.manager && (!s.settings.enabled || s.wheels.isEmpty)) {
            return _Message(icon: Icons.casino_outlined, title: context.t('wheel.noWheel'), body: context.t('wheel.noWheelBody'));
          }
          final st = s.status;
          if (st == null) return const Center(child: CircularProgressIndicator());
          final season = context.watch<SeasonCubit>().state;
          final skin = resolveSkin(st.wheel, season, s.settings);
          final segments = st.wheel.segments;
          final e = st.eligibility;
          final canSpin = (s.manager ? true : e.ok) && !_spinning && st.report.valid;
          return Stack(
            children: [
              if (skin.effects.isNotEmpty)
                Positioned.fill(child: IgnorePointer(child: SeasonEffectsOverlay(effects: skin.effects, enabled: season.effectsOn))),
              ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (s.wheels.length > 1)
                    SizedBox(
                      height: 44,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          for (final w in s.wheels)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(end: 8),
                              child: ChoiceChip(
                                label: Text(wheelText(context, w.nameAr, w.nameEn)),
                                selected: w.id == s.selectedId,
                                onSelected: _spinning ? null : (_) => context.read<WheelCubit>().choose(w.id),
                              ),
                            ),
                        ],
                      ),
                    ),
                  if (isHotWheelId(st.wheel.id))
                    HotCampaignBanner(campaignId: hotCampaignIdOf(st.wheel.id), onEnded: () => context.read<WheelCubit>().refreshStatus())
                  else if (s.manager)
                    _AdminBar(wheel: st.wheel, enabled: s.settings.enabled),
                  const SizedBox(height: 8),
                  if (st.config != null && wheelText(context, st.config!.titleAr, st.config!.titleEn).isNotEmpty)
                    Text(wheelText(context, st.config!.titleAr, st.config!.titleEn), style: AppText.caption.copyWith(color: AppColors.wine, fontWeight: FontWeight.w700), textAlign: TextAlign.center),
                  Text(wheelText(context, st.wheel.nameAr, st.wheel.nameEn), style: AppText.h2, textAlign: TextAlign.center),
                  if (wheelText(context, st.wheel.descriptionAr, st.wheel.descriptionEn).isNotEmpty)
                    Text(wheelText(context, st.wheel.descriptionAr, st.wheel.descriptionEn), style: AppText.bodyMuted, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  Center(
                    child: AnimatedBuilder(
                      animation: _anim,
                      builder: (_, _) => WheelView(
                        prizes: segments,
                        style: skin.style,
                        angle: _anim.isAnimating || _anim.isCompleted ? _turn.value : _rest,
                        arabic: context.isArabic,
                        size: math.min(MediaQuery.sizeOf(context).width - 56, 340),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (s.manager)
                    Center(child: Text(context.t('wheel.a.testMode'), style: AppText.body.copyWith(color: AppColors.wine)))
                  else if (e.ok && st.allowance != null)
                    _allowance(context, st)
                  else if (e.ok)
                    Center(
                      child: Text(
                        e.remaining == null ? context.t('wheel.unlimited') : context.t('wheel.remaining', {'n': e.remaining}),
                        style: AppText.body.copyWith(color: AppColors.wine),
                      ),
                    )
                  else
                    SaleebCard(
                      child: Row(
                        children: [
                          Icon(Icons.info_outline, color: AppColors.wine),
                          const SizedBox(width: 10),
                          Expanded(child: Text(_reason(context, e), style: AppText.body)),
                        ],
                      ),
                    ),
                  const SizedBox(height: 10),
                  PrimaryButton(
                    gold: true,
                    icon: Icons.casino_outlined,
                    loading: _spinning,
                    label: context.t(s.manager ? 'wheel.a.testSpin' : 'wheel.spin'),
                    onPressed: canSpin ? () => _spin(context, st, skin) : null,
                  ),
                  _buyButton(context, st, s.manager),
                  if (!s.manager) Center(child: TextButton.icon(onPressed: () => showMyWheelHistory(context), icon: const Icon(Icons.history, size: 18), label: Text(context.t('lw.myHistory')))),
                  if (!st.report.valid) Padding(padding: const EdgeInsets.only(top: 8), child: Text(context.t('wheel.err.misconfigured'), style: AppText.caption)),
                  const SizedBox(height: 18),
                  Text(context.t('wheel.prizes'), style: AppText.h3),
                  const SizedBox(height: 6),
                  for (final p in segments)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(wheelIcon(p.icon), color: AppColors.wine),
                      title: Text(wheelText(context, p.nameAr, p.nameEn)),
                      subtitle: p.descriptionAr.isEmpty && p.descriptionEn.isEmpty ? null : Text(wheelText(context, p.descriptionAr, p.descriptionEn), maxLines: 1, overflow: TextOverflow.ellipsis),
                      trailing: s.manager
                          ? IconButton(tooltip: context.t('common.edit'), icon: const Icon(Icons.edit_outlined), onPressed: () => context.go(LwRoutes.editor(st.wheel.id)))
                          : (!p.isTryAgain && !p.winnable(DateTime.now()) ? Text(context.t('wheel.unavailable'), style: AppText.caption) : null),
                    ),
                  const SizedBox(height: 14),
                  if (!s.manager) Text(context.t('wheel.myWins'), style: AppText.h3),
                  if (!s.manager && st.history.isEmpty) Text(context.t('wheel.noWins'), style: AppText.bodyMuted),
                  for (final h in st.history.take(20))
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(h.isWin ? Icons.emoji_events_outlined : Icons.replay_rounded, color: AppColors.wine),
                      title: Text(wheelText(context, h.prizeNameAr, h.prizeNameEn)),
                      subtitle: Text('${context.l10n.dayMonth(h.at)} ${context.l10n.time(h.at)}'),
                      trailing: h.isWin && !h.collected
                          ? TextButton(
                              onPressed: () async {
                                final cubit = context.read<WheelCubit>();
                                final r = await cubit.repo.collect(context.me, h.id);
                                if (!context.mounted) return;
                                if (r is Err<void>) {
                                  showFailure(context, r.failure);
                                } else {
                                  showAppSnack(context, context.t('wheel.collected'));
                                  await cubit.refreshStatus();
                                }
                              },
                              child: Text(context.t('wheel.collect')),
                            )
                          : (h.isWin ? Text(context.t('wheel.done'), style: AppText.caption) : null),
                    ),
                  const SizedBox(height: 24),
                ],
              ),
              if (_celebrate) const IgnorePointer(child: CelebrationLayer()),
            ],
          );
        },
      ),
    );
  }
}

Widget failureView0(BuildContext context, Failure? f, VoidCallback retry) => _Message(
  icon: Icons.error_outline,
  title: context.t('state.errorMsg'),
  body: '',
  action: PrimaryButton(label: context.t('common.retry'), onPressed: retry),
);

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.title, required this.body, this.action});

  final IconData icon;
  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 64, color: AppColors.wine),
          const SizedBox(height: 12),
          Text(title, style: AppText.h2, textAlign: TextAlign.center),
          if (body.isNotEmpty) ...[const SizedBox(height: 6), Text(body, style: AppText.bodyMuted, textAlign: TextAlign.center)],
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    ),
  );
}

/// Shown to wheel managers (admin): where this wheel stands and quick links to
/// edit its prizes.
class _AdminBar extends StatelessWidget {
  const _AdminBar({required this.wheel, required this.enabled});

  final LuckyWheel wheel;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final visible = enabled && wheel.isLive;
    final why = !enabled
        ? 'wheel.a.hiddenGlobal'
        : !wheel.enabled
        ? 'wheel.a.hiddenDisabled'
        : !wheel.published
        ? 'wheel.a.hiddenDraft'
        : 'wheel.a.hiddenDates';
    return SaleebCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(visible ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: AppColors.wine),
              const SizedBox(width: 8),
              Expanded(child: Text(context.t(visible ? 'wheel.a.visibleToStudents' : why), style: AppText.body)),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              PrimaryButton(icon: Icons.edit_outlined, label: context.t('wheel.a.editPrizes'), onPressed: () => context.go(LwRoutes.editor(wheel.id))),
              SecondaryButton(icon: Icons.tune, label: context.t('wheel.a.manage'), onPressed: () => context.go(DashRoutes.wheel)),
            ],
          ),
        ],
      ),
    );
  }
}
