import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/core/dialogs/dialog_config.dart';
import 'package:saleeb_app/core/dialogs/dialog_theme_manager.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/features/dashboard/presentation/widgets/dash_widgets.dart';
import 'package:saleeb_app/features/dashboard/presentation/widgets/hex_color_field.dart';
import 'package:saleeb_app/features/seasons/presentation/season_cubit.dart';

/// Admin: configure how every dialog looks (all kinds, per season), preview
/// them and restore defaults. Changes are saved as they are made.
class DashDialogsPage extends StatefulWidget {
  const DashDialogsPage({super.key});

  @override
  State<DashDialogsPage> createState() => _DashDialogsPageState();
}

class _DashDialogsPageState extends State<DashDialogsPage> {
  final _mgr = sl<DialogThemeManager>();

  /// `null` = all seasons.
  String? _scope;
  DialogKind _kind = DialogKind.success;

  @override
  void initState() {
    super.initState();
    _mgr.addListener(_rebuild);
  }

  @override
  void dispose() {
    _mgr.removeListener(_rebuild);
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  KindStyle get _current => (_scope == null ? _mgr.config.globalOf(_kind) : _mgr.config.seasonalOf(_scope, _kind)) ?? const KindStyle();

  Future<void> _set(KindStyle s) => _mgr.save(_scope == null ? _mgr.config.withGlobal(_kind, s) : _mgr.config.withSeasonal(_scope!, _kind, s));

  Future<void> _preview(DialogKind k) async {
    // Preview through the real dialogs so what the admin sees is what users get.
    final msg = context.t('dash.dlg.sampleMsg');
    switch (k) {
      case DialogKind.success:
        await AppDialogs.success(context, message: msg);
      case DialogKind.error:
        await AppDialogs.error(context, message: msg);
      case DialogKind.warning:
        await AppDialogs.warning(context, message: msg);
      case DialogKind.info:
        await AppDialogs.info(context, message: msg);
      case DialogKind.confirm:
        await AppDialogs.confirm(context, message: msg);
    }
  }

  Future<void> _previewAll() async {
    for (final k in DialogKind.values) {
      if (!mounted) return;
      await _preview(k);
    }
  }

  @override
  Widget build(BuildContext context) {
    final seasons = context.watch<SeasonCubit>().state.catalog.seasons;
    final cfg = _mgr.config;
    final st = _current;
    final resolved = _mgr.resolve(_kind, season: _scope == null ? dialogSeasonOf(context) : null);
    return ListView(
      children: [
        Text(context.t('dash.m.dialogs'), style: AppText.h1),
        Text(context.t('dash.dlg.hint'), style: AppText.bodyMuted),
        const SizedBox(height: 16),
        Panel(
          title: context.t('dash.dlg.general'),
          child: Column(
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.t('dash.dlg.follow')),
                subtitle: Text(context.t('dash.dlg.followHint')),
                value: cfg.followSeason,
                onChanged: (v) => _mgr.save(cfg.withFollow(v)),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  SecondaryButton(label: context.t('dash.dlg.previewAll'), icon: Icons.slideshow_rounded, onPressed: _previewAll),
                  SecondaryButton(
                    label: context.t('dash.dlg.reset'),
                    icon: Icons.restore_rounded,
                    onPressed: () async {
                      final ok = await AppDialogs.confirm(context, destructive: true, message: context.t('dash.dlg.resetConfirm'));
                      if (ok) await _mgr.reset();
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Panel(
          title: context.t('dash.dlg.edit'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<String?>(
                isExpanded: true,
                initialValue: _scope,
                decoration: InputDecoration(labelText: context.t('dash.dlg.scope')),
                items: [
                  DropdownMenuItem<String?>(value: null, child: Text(context.t('dash.dlg.allSeasons'))),
                  for (final s in seasons) DropdownMenuItem<String?>(value: s.id, child: Text(context.isArabic ? s.nameAr : s.nameEn, overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) => setState(() => _scope = v),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  for (final k in DialogKind.values)
                    ChoiceChip(
                      label: Text(context.t('dash.dlg.kind.${k.name}')),
                      selected: _kind == k,
                      onSelected: (_) => setState(() => _kind = k),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              _swatchRow(context, resolved),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, c) {
                  final w = c.maxWidth >= 640 ? (c.maxWidth - 12) / 2 : c.maxWidth;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      SizedBox(width: w, child: HexColorField(label: context.t('dash.dlg.accent'), value: st.accent, fallback: resolved.accent, onChanged: (v) => _set(v == null ? st.copyWith(clearAccent: true) : st.copyWith(accent: v)))),
                      SizedBox(width: w, child: HexColorField(label: context.t('dash.dlg.background'), value: st.background, fallback: resolved.background, onChanged: (v) => _set(v == null ? st.copyWith(clearBackground: true) : st.copyWith(background: v)))),
                      SizedBox(width: w, child: HexColorField(label: context.t('dash.dlg.text'), value: st.text, fallback: resolved.text, onChanged: (v) => _set(v == null ? st.copyWith(clearText: true) : st.copyWith(text: v)))),
                      SizedBox(width: w, child: HexColorField(label: context.t('dash.dlg.button'), value: st.button, fallback: resolved.button, onChanged: (v) => _set(v == null ? st.copyWith(clearButton: true) : st.copyWith(button: v)))),
                      SizedBox(width: w, child: HexColorField(label: context.t('dash.dlg.buttonText'), value: st.buttonText, fallback: resolved.buttonText, onChanged: (v) => _set(v == null ? st.copyWith(clearButtonText: true) : st.copyWith(buttonText: v)))),
                      SizedBox(
                        width: w,
                        child: DropdownButtonFormField<String?>(
                          isExpanded: true,
                          initialValue: st.icon,
                          decoration: InputDecoration(labelText: context.t('dash.dlg.icon')),
                          items: [
                            DropdownMenuItem<String?>(value: null, child: Text(context.t('dash.dlg.auto'))),
                            for (final e in dialogIcons.entries) DropdownMenuItem<String?>(value: e.key, child: Text(e.key)),
                          ],
                          onChanged: (v) => _set(v == null ? st.copyWith(clearIcon: true) : st.copyWith(icon: v)),
                        ),
                      ),
                      SizedBox(
                        width: w,
                        child: DropdownButtonFormField<String?>(
                          isExpanded: true,
                          initialValue: st.animation,
                          decoration: InputDecoration(labelText: context.t('dash.dlg.animation')),
                          items: [
                            DropdownMenuItem<String?>(value: null, child: Text(context.t('dash.dlg.auto'))),
                            for (final a in KindStyle.animations) DropdownMenuItem<String?>(value: a, child: Text(context.t('dash.dlg.anim.$a'))),
                          ],
                          onChanged: (v) => _set(v == null ? st.copyWith(clearAnimation: true) : st.copyWith(animation: v)),
                        ),
                      ),
                      SizedBox(
                        width: w,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${context.t('dash.dlg.radius')}: ${(st.radius ?? resolved.radius).round()}', style: AppText.caption),
                            Slider(
                              min: 0,
                              max: 40,
                              divisions: 20,
                              value: (st.radius ?? resolved.radius).clamp(0, 40).toDouble(),
                              onChanged: (v) => _set(st.copyWith(radius: v)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.t('dash.dlg.haptic')),
                value: st.haptic ?? resolved.haptic,
                onChanged: (v) => _set(st.copyWith(haptic: v)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.t('dash.dlg.sound')),
                value: st.sound ?? resolved.sound,
                onChanged: (v) => _set(st.copyWith(sound: v)),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  PrimaryButton(label: context.t('dash.dlg.preview'), icon: Icons.visibility_outlined, onPressed: () => _preview(_kind)),
                  SecondaryButton(label: context.t('dash.dlg.clearKind'), icon: Icons.layers_clear_outlined, onPressed: () => _set(const KindStyle())),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// A static look at all five kinds with the current configuration.
  Widget _swatchRow(BuildContext context, ResolvedDialogStyle _) => Wrap(
    spacing: 10,
    runSpacing: 10,
    children: [
      for (final k in DialogKind.values)
        Builder(
          builder: (context) {
            final r = _mgr.resolve(k, season: _scope == null ? dialogSeasonOf(context) : null);
            return InkWell(
              borderRadius: BorderRadius.circular(r.radius.clamp(6, 20)),
              onTap: () => setState(() => _kind = k),
              child: Container(
                width: 92,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: r.background,
                  borderRadius: BorderRadius.circular(r.radius.clamp(6, 20)),
                  border: Border.all(color: _kind == k ? r.accent : r.accent.withValues(alpha: 0.3), width: _kind == k ? 2 : 1),
                ),
                child: Column(
                  children: [
                    Icon(r.icon, color: r.accent, size: 26),
                    const SizedBox(height: 4),
                    Text(context.t('dash.dlg.kind.${k.name}'), style: AppText.caption.copyWith(color: r.text)),
                    const SizedBox(height: 6),
                    Container(height: 6, width: 44, decoration: BoxDecoration(color: r.button, borderRadius: BorderRadius.circular(3))),
                  ],
                ),
              ),
            );
          },
        ),
    ],
  );
}
