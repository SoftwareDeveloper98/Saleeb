import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_snack.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/features/seasons/domain/season_theme.dart';
import 'package:saleeb_app/features/seasons/presentation/admin/admin_common.dart';
import 'package:saleeb_app/features/seasons/presentation/admin/seasons_calendar_page.dart';
import 'package:saleeb_app/features/seasons/presentation/season_cubit.dart';

/// All themes: preview, edit, enable/disable, duplicate, delete (custom only).
class SeasonThemesPage extends StatelessWidget {
  const SeasonThemesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SaleebPage(
      title: context.t('season.themes'),
      onBack: () => context.canPop() ? context.pop() : context.go(AppRoutes.staffSeasons),
      child: BlocBuilder<SeasonCubit, SeasonState>(
        buildWhen: (a, b) => a.catalog != b.catalog,
        builder: (context, s) {
          final cubit = context.read<SeasonCubit>();
          final me = context.me;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final t in s.catalog.themes)
                SaleebCard(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _Swatches(t),
                          const SizedBox(width: 10),
                          Expanded(child: Text(pickName(context, t), style: AppText.h3)),
                          Switch(
                            value: t.enabled,
                            activeColor: AppColors.wine,
                            onChanged: (v) async {
                              final r = await cubit.saveTheme(me, t.copyWith(enabled: v));
                              if (!context.mounted) return;
                              reportFailure(context, r);
                            },
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 4,
                        children: [
                          TextButton.icon(
                            onPressed: () {
                              cubit.previewThemeDraft(t);
                              showAppSnack(context, context.t('season.previewing'));
                            },
                            icon: const Icon(Icons.visibility_outlined, size: 18),
                            label: Text(context.t('season.preview')),
                          ),
                          TextButton.icon(
                            onPressed: () => context.push(AppRoutes.staffSeasonTheme(t.id)),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: Text(context.t('common.edit')),
                          ),
                          TextButton.icon(
                            onPressed: () async {
                              final copy = SeasonTheme.fromJson({
                                ...t.toJson(),
                                'id': 'custom_${DateTime.now().microsecondsSinceEpoch}',
                                'builtIn': false,
                                'nameAr': '${t.nameAr} ${trFor(AppLocales.ar, 'common.copySuffix')}',
                                'nameEn': '${t.nameEn} ${trFor(AppLocales.en, 'common.copySuffix')}',
                              });
                              final r = await cubit.saveTheme(me, copy);
                              if (!context.mounted) return;
                              if (reportFailure(context, r)) context.push(AppRoutes.staffSeasonTheme(copy.id));
                            },
                            icon: const Icon(Icons.copy_outlined, size: 18),
                            label: Text(context.t('season.duplicate')),
                          ),
                          if (!t.builtIn)
                            TextButton.icon(
                              onPressed: () async {
                                if (!await confirmDialog(context, context.t('season.deleteThemeQ'))) return;
                                final r = await cubit.deleteTheme(me, t.id);
                                if (!context.mounted) return;
                                reportFailure(context, r);
                              },
                              icon: const Icon(Icons.delete_outline, size: 18),
                              label: Text(context.t('common.delete')),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              if (s.isPreviewing) SecondaryButton(label: context.t('season.stopPreview'), onPressed: cubit.stopPreview),
            ],
          );
        },
      ),
    );
  }
}

class _Swatches extends StatelessWidget {
  const _Swatches(this.theme);

  final SeasonTheme theme;

  @override
  Widget build(BuildContext context) {
    final keys = ['primary', 'accent', 'background'];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final k in keys)
          Container(
            width: 18,
            height: 18,
            margin: const EdgeInsetsDirectional.only(end: 2),
            decoration: BoxDecoration(
              color: Color(theme.palette[k] ?? 0xFFCCCCCC),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.black26, width: 0.5),
            ),
          ),
      ],
    );
  }
}
