import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';

/// A browsable index of the additional prayer topics requested for the Agpeya.
/// The copy below the titles is a summary supplied by the user, not prayer text.
class AgpeyaOtherPrayersPage extends StatelessWidget {
  const AgpeyaOtherPrayersPage({super.key});

  static const _prayers = [
    ('repentance', Icons.favorite_outline_rounded),
    ('beforeConfession', Icons.self_improvement_rounded),
    ('afterConfession', Icons.check_circle_outline_rounded),
    ('beforeCommunion', Icons.church_outlined),
    ('afterCommunion', Icons.volunteer_activism_outlined),
    ('beforeMeal', Icons.restaurant_outlined),
    ('afterMeal', Icons.local_dining_outlined),
    ('guidance', Icons.explore_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    return SaleebPage(
      title: context.t('agpeya.otherPrayers'),
      subtitle: context.t('agpeya.otherPrayers.subtitle'),
      onBack: context.backOrHome,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SaleebCard(
                    borderColor: AppColors.gold,
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline_rounded, color: AppColors.wine),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            context.t('agpeya.otherPrayers.notice'),
                            style: AppText.body.copyWith(
                              color: AppColors.textDark,
                              height: 1.6,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final prayer in _prayers)
                    _PrayerTopicCard(id: prayer.$1, icon: prayer.$2),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PrayerTopicCard extends StatelessWidget {
  const _PrayerTopicCard({required this.id, required this.icon});

  final String id;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SaleebCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.blush,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.5)),
            ),
            child: Icon(icon, color: AppColors.wine, size: 23),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.t('agpeya.otherPrayers.$id.title'),
                  style: AppText.h3.copyWith(color: AppColors.textDark),
                ),
                const SizedBox(height: 5),
                Text(
                  context.t('agpeya.otherPrayers.$id.summary'),
                  style: AppText.body.copyWith(
                    color: AppColors.textMuted,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  context.t('agpeya.otherPrayers.textPending'),
                  style: AppText.caption.copyWith(
                    color: AppColors.wine,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
