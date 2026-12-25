import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/features/hot_campaigns/domain/hot_campaign_models.dart';
import 'package:saleeb_app/features/hot_campaigns/domain/hot_campaign_repository.dart';
import 'package:saleeb_app/features/hot_campaigns/presentation/hot_countdown.dart';
import 'package:saleeb_app/features/hot_campaigns/presentation/hot_look.dart';
import 'package:saleeb_app/features/seasons/presentation/season_cubit.dart';

/// The campaign header of the Lucky Wheel page: title, promo text, live
/// countdown, the rules in force and redemption instructions. It reloads when
/// the campaign configuration changes and tells the page ([onEnded]) when the
/// run ends while the page is open, so the page can lock the spin button; the
/// repository refuses the spin anyway.
class HotCampaignBanner extends StatefulWidget {
  const HotCampaignBanner({required this.campaignId, required this.onEnded, super.key});

  final String campaignId;
  final VoidCallback onEnded;

  @override
  State<HotCampaignBanner> createState() => _HotCampaignBannerState();
}

class _HotCampaignBannerState extends State<HotCampaignBanner> {
  final _repo = sl<HotCampaignRepository>();
  HotCampaignView? _view;
  bool _visitTracked = false;
  bool _endedShown = false;

  @override
  void initState() {
    super.initState();
    _repo.changes.addListener(_load);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _repo.changes.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final r = await _repo.viewFor(context.me, widget.campaignId);
    if (!mounted) return;
    setState(() => _view = r.valueOrNull);
    if (!_visitTracked && r.valueOrNull != null) {
      _visitTracked = true;
      _repo.track(context.me, widget.campaignId, HotEvent.visit);
    }
  }

  Future<void> _ended() async {
    widget.onEnded();
    await _load();
    if (!mounted || _endedShown) return;
    _endedShown = true;
    await AppDialogs.warning(context, title: context.t('hot.expiredTitle'), message: context.t('hot.err.expired'));
  }

  @override
  Widget build(BuildContext context) {
    final v = _view;
    if (v == null) return const SizedBox.shrink();
    final c = v.campaign;
    final a = c.appearance;
    final look = HotLook.resolve(a, context.watch<SeasonCubit>().state);
    final now = _repo.now();
    final active = v.activeAt(now);
    final scheduled = v.phase == HotPhase.scheduled && v.window != null;
    final String statusKey = active ? 'hot.endsIn' : (scheduled ? 'hot.startsIn' : (v.phase == HotPhase.ended ? 'hot.ended' : 'hot.notActive'));
    final target = active ? v.window!.end : (scheduled ? v.window!.start : null);
    final el = c.eligibility;
    final instr = hotText(context, c.prizes.instructionsAr, c.prizes.instructionsEn);
    final onColor = look.icon;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [look.background, Color.alphaBlend(look.border.withValues(alpha: 0.25), look.background)], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: look.border, width: 1.5),
        boxShadow: [BoxShadow(color: look.glow.withValues(alpha: active ? 0.45 : 0.15), blurRadius: 16)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (c.image != null && c.image!.isNotEmpty)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 10),
                  child: ClipRRect(borderRadius: BorderRadius.circular(10), child: AppImage(c.image!, width: 44, height: 44)),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (active)
                          Container(
                            margin: const EdgeInsetsDirectional.only(end: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppColors.danger, AppColors.warning]), borderRadius: BorderRadius.circular(10)),
                            child: Text(a.badgeText, style: const TextStyle(color: AppColors.white, fontSize: 11, fontWeight: FontWeight.w900)),
                          ),
                        Expanded(child: Text(c.title(context), style: AppText.h3.copyWith(color: onColor))),
                      ],
                    ),
                    if (c.subtitle(context).isNotEmpty) Text(c.subtitle(context), style: AppText.body.copyWith(color: onColor.withValues(alpha: 0.9))),
                  ],
                ),
              ),
            ],
          ),
          if (c.description(context).isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(c.description(context), style: AppText.caption.copyWith(color: onColor.withValues(alpha: 0.85)))),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Icon(active ? Icons.timer_outlined : Icons.schedule, size: 18, color: look.border),
              Text('${context.t(statusKey)} ', style: AppText.body.copyWith(color: onColor)),
              if (target != null && (a.showCountdown || scheduled))
                HotCountdown(target: target, now: _repo.now, style: AppText.h3.copyWith(color: look.border), onDone: active ? _ended : _load),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _Chip(context.t('hot.rule.spins', {'n': el.spinsAllowed}), look),
              if (el.cooldownMinutes > 0) _Chip(context.t('hot.rule.cooldown', {'n': el.cooldownMinutes}), look),
              if (el.maxWinsPerUser != null) _Chip(context.t('hot.rule.maxWins', {'n': el.maxWinsPerUser}), look),
              if (el.minPoints > 0) _Chip(context.t('hot.rule.minPoints', {'n': el.minPoints}), look),
            ],
          ),
          if (instr.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text('${context.t('hot.howToCollect')}: $instr', style: AppText.caption.copyWith(color: onColor.withValues(alpha: 0.9)))),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.text, this.look);

  final String text;
  final HotLook look;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: look.icon.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(10), border: Border.all(color: look.border.withValues(alpha: 0.6))),
    child: Text(text, style: AppText.caption.copyWith(color: look.icon)),
  );
}
