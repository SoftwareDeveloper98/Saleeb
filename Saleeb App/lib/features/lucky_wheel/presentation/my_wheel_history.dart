import 'package:saleeb_app/core/widgets/windowed_list_view.dart';
import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/features/family_content/domain/content_core.dart' show CairoTime;
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_repository.dart';

/// The signed-in user's OWN participation history: date, family wheel,
/// campaign, prize, free or points-based, redemption status. The repository
/// only ever returns records of this user.
Future<void> showMyWheelHistory(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => const _MyHistory(),
);

class _MyHistory extends StatelessWidget {
  const _MyHistory();

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.75,
      child: FutureBuilder(
        future: sl<WheelRepository>().myHistory(me),
        builder: (context, snap) {
          if (!snap.hasData) return const SkeletonScreen();
          final list = snap.data!.valueOrNull;
          if (list == null) return Center(child: Text(context.t('state.errorMsg')));
          if (list.isEmpty) return Center(child: Text(context.t('lw.noHistory'), style: AppText.bodyMuted));
          final now = DateTime.now().toUtc();
          return WindowedListView<MySpin>(
            pageSize: 25,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            items: list,
            header: [Text(context.t('lw.myHistory'), style: AppText.h2), const SizedBox(height: 8)],
            itemBuilder: (context, h, _) =>
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(h.spin.isWin ? Icons.emoji_events_outlined : Icons.replay_rounded, color: AppColors.wine),
                  title: Text(context.isArabic ? h.spin.prizeNameAr : h.spin.prizeNameEn),
                  subtitle: Text(
                    [
                      CairoTime.format(h.spin.at),
                      context.isArabic ? h.wheelNameAr : h.wheelNameEn,
                      if (h.campaignNameAr != null) context.isArabic ? h.campaignNameAr! : (h.campaignNameEn ?? h.campaignNameAr!),
                      context.t(h.spin.isPaid ? 'lw.spin.points' : 'lw.spin.free'),
                    ].join(' · '),
                  ),
                  trailing: h.redemption == null ? null : Text(context.t('lw.red.${h.redemption!.statusAt(now).name}'), style: AppText.caption),
                ),
          );
        },
      ),
    );
  }
}
