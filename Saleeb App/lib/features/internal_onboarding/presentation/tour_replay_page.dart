import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/core/widgets/state_views.dart';
import 'package:saleeb_app/features/home_config/presentation/home_presets.dart';
import 'package:saleeb_app/features/internal_onboarding/domain/tour_models.dart';
import 'package:saleeb_app/features/internal_onboarding/domain/tour_repository.dart';
import 'package:saleeb_app/features/internal_onboarding/presentation/tour_dialog.dart';
import 'package:saleeb_app/features/seasons/presentation/season_cubit.dart';

/// Tours the user already saw and the admin allowed to replay.
class TourReplayPage extends StatefulWidget {
  const TourReplayPage({super.key});

  @override
  State<TourReplayPage> createState() => _TourReplayPageState();
}

class _TourReplayPageState extends State<TourReplayPage> {
  final _repo = sl<InternalOnboardingRepository>();
  List<TourCampaign>? _items;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final r = await _repo.replayable(context.me);
    if (mounted) setState(() => _items = r.valueOrNull ?? const []);
  }

  Future<void> _play(TourCampaign c) async {
    final plan = (await _repo.planFor(context.me, c.id, seasonId: sl<SeasonCubit>().state.season?.id)).valueOrNull;
    if (plan == null || plan.slides.isEmpty || !mounted) return;
    await showTourDialog(context, plan: plan, onAction: (r) {
      Navigator.of(context, rootNavigator: true).maybePop();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) openHomeRoute(context, r);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return SaleebPage(
      title: context.t('tour.replayTitle'),
      onBack: context.backOrHome,
      child: items == null
          ? const SkeletonScreen()
          : items.isEmpty
          ? EmptyState(title: context.t('tour.replayEmpty'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(context.t('tour.replayHint'), style: AppText.caption),
                const SizedBox(height: 8),
                for (final c in items)
                  SaleebCard(
                    margin: const EdgeInsets.only(bottom: 10),
                    onTap: () => _play(c),
                    child: Row(
                      children: [
                        Icon(Icons.play_circle_outline, color: AppColors.wine),
                        const SizedBox(width: 12),
                        Expanded(child: Text(c.name(context.isArabic), style: AppText.h3)),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}
