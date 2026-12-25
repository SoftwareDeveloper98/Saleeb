import 'package:flutter/material.dart';
import 'package:saleeb_app/core/media/media_models.dart';
import 'package:saleeb_app/core/media/media_selector.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/layout/responsive.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/app_snack.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/core/async/async_state.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/features/seasons/domain/season_theme.dart';
import 'package:saleeb_app/features/seasons/presentation/admin/admin_common.dart';
import 'package:saleeb_app/features/seasons/presentation/season_cubit.dart';
import 'package:saleeb_app/features/seasons/presentation/season_decorations.dart';

const _alignments = ['topStart', 'topEnd', 'bottomStart', 'bottomEnd', 'center'];
const _platformKeys = ['androidIcon', 'iosIcon', 'webIcon', 'splashImage'];

/// Edits one theme: names, 20 colour slots (with contrast warnings), type,
/// effects, decorations, background/banner assets and platform assets.
/// "Preview" shows the unsaved draft app-wide without publishing it.
class SeasonThemeEditorPage extends StatefulWidget {
  const SeasonThemeEditorPage({required this.themeId, super.key});

  final String themeId;

  @override
  State<SeasonThemeEditorPage> createState() => _SeasonThemeEditorPageState();
}

class _SeasonThemeEditorPageState extends State<SeasonThemeEditorPage> {
  SeasonTheme? _t;
  late final SeasonCubit _cubit = context.read<SeasonCubit>();

  @override
  void initState() {
    super.initState();
    _t = _cubit.state.catalog.themeById(widget.themeId);
  }

  @override
  void dispose() {
    // A draft preview never outlives the editor.
    if (_cubit.state.previewTheme != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_cubit.isClosed) _cubit.stopPreview();
      });
    }
    super.dispose();
  }

  void _set(SeasonTheme t) => setState(() => _t = t);

  Future<void> _save() async {
    final t = _t!;
    final f = await _cubit.saveTheme(context.me, t);
    if (!mounted) return;
    if (reportFailure(context, f)) showAppSnack(context, context.t('season.done'));
  }

  Future<String?> _pick() => pickManagedImage(context, const MediaFieldSpec(feature: 'season.theme', category: MediaCategory.seasons, allowAnimated: true));

  @override
  Widget build(BuildContext context) {
    final t = _t;
    void back() => context.canPop() ? context.pop() : context.go(AppRoutes.staffSeasonThemes);
    if (t == null) {
      return SaleebPage(title: context.t('season.themes'), onBack: back, child: failureView(context, const NotFoundFailure('theme'), () {}));
    }
    final warnings = t.contrastWarnings();
    return SaleebPage(
      title: context.t('season.editTheme'),
      onBack: back,
      child: ReadableWidth(
        maxWidth: 760,
        child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AdminField(label: context.t('season.nameAr'), value: t.nameAr, onChanged: (v) => _t = t.copyWith(nameAr: v)),
          AdminField(label: context.t('season.nameEn'), value: t.nameEn, onChanged: (v) => _t = t.copyWith(nameEn: v)),
          AdminField(label: context.t('season.descAr'), value: t.descriptionAr, onChanged: (v) => _t = t.copyWith(descriptionAr: v)),
          AdminField(label: context.t('season.descEn'), value: t.descriptionEn, onChanged: (v) => _t = t.copyWith(descriptionEn: v)),
          SwitchListTile(contentPadding: EdgeInsets.zero, value: t.enabled, title: Text(context.t('season.enabled')), onChanged: (v) => _set(t.copyWith(enabled: v))),
          Row(
            children: [
              Expanded(child: PrimaryButton(label: context.t('common.save'), onPressed: _save)),
              const SizedBox(width: 8),
              Expanded(
                child: SecondaryButton(
                  label: context.t('season.preview'),
                  onPressed: () {
                    _cubit.previewThemeDraft(t);
                    showAppSnack(context, context.t('season.previewing'));
                  },
                ),
              ),
            ],
          ),
          AdminSection(context.t('season.palette')),
          if (warnings.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('${context.t('season.contrastWarn')}: ${warnings.join(', ')}', style: AppText.caption.copyWith(color: AppColors.danger)),
            ),
          SaleebCard(
            child: Column(
              children: [
                for (final k in paletteKeys)
                  _PaletteRow(
                    key: ValueKey('${t.id}_$k'),
                    name: k,
                    value: t.palette[k],
                    onHex: (v) {
                      final c = parseHex(v);
                      if (c != null) _set(t.copyWith(palette: {...t.palette, k: c}));
                    },
                  ),
              ],
            ),
          ),
          AdminSection(context.t('season.typography')),
          SaleebCard(
            child: Column(
              children: [
                _SliderRow(
                  label: context.t('season.headingWeight'),
                  value: t.headingWeight.toDouble(),
                  min: 500,
                  max: 900,
                  divisions: 4,
                  onChanged: (v) => _set(t.copyWith(headingWeight: v.round())),
                ),
                _SliderRow(
                  label: context.t('season.fontScale'),
                  value: t.fontScale,
                  min: 0.9,
                  max: 1.2,
                  divisions: 6,
                  onChanged: (v) => _set(t.copyWith(fontScale: v)),
                ),
              ],
            ),
          ),
          AdminSection(context.t('season.shape')),
          SaleebCard(
            child: Column(
              children: [
                DropdownButtonFormField<String>(
                  value: t.shape.card,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: context.t('season.cardStyle')),
                  items: [for (final x in ThemeShape.cardStyles) DropdownMenuItem(value: x, child: Text(context.t('season.card.$x')))],
                  onChanged: (v) => _set(t.copyWith(shape: t.shape.copyWith(card: v))),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: t.shape.header,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: context.t('season.headerStyle')),
                  items: [for (final x in ThemeShape.headerStyles) DropdownMenuItem(value: x, child: Text(context.t('season.header.$x')))],
                  onChanged: (v) => _set(t.copyWith(shape: t.shape.copyWith(header: v))),
                ),
              ],
            ),
          ),
          Text(context.t('season.shapeHint'), style: AppText.caption),
          AdminSection(context.t('season.effectsTitle')),
          for (final (i, e) in t.effects.indexed)
            SaleebCard(
              margin: const EdgeInsets.only(bottom: 8),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: seasonEffectTypes.contains(e.type) ? e.type : 'none',
                          isExpanded: true,
                          items: [for (final x in seasonEffectTypes) DropdownMenuItem(value: x, child: Text(context.t('season.fx.$x')))],
                          onChanged: (v) => _set(t.copyWith(effects: [...t.effects]..[i] = _fx(e, type: v))),
                        ),
                      ),
                      IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => _set(t.copyWith(effects: [...t.effects]..removeAt(i)))),
                    ],
                  ),
                  if (e.type == 'icons')
                    DropdownButtonFormField<String>(
                      value: seasonIcons.containsKey(e.value) ? e.value : null,
                      isExpanded: true,
                      decoration: InputDecoration(labelText: context.t('season.fxGlyph')),
                      items: [for (final x in seasonIcons.entries) DropdownMenuItem(value: x.key, child: Row(children: [Icon(x.value, size: 18), const SizedBox(width: 8), Flexible(child: Text(x.key, overflow: TextOverflow.ellipsis))]))],
                      onChanged: (v) => _set(t.copyWith(effects: [...t.effects]..[i] = _fx(e, value: v))),
                    ),
                  _SliderRow(label: context.t('season.intensity'), value: e.intensity, min: 0, max: 1, onChanged: (v) => _set(t.copyWith(effects: [...t.effects]..[i] = e.copyWith(intensity: v)))),
                  _SliderRow(label: context.t('season.speed'), value: e.speed, min: 0.2, max: 3, onChanged: (v) => _set(t.copyWith(effects: [...t.effects]..[i] = e.copyWith(speed: v)))),
                ],
              ),
            ),
          TextButton.icon(
            onPressed: () => _set(t.copyWith(effects: [...t.effects, const ThemeEffect(type: 'sparkles')])),
            icon: const Icon(Icons.add),
            label: Text(context.t('season.addEffect')),
          ),
          Text(context.t('season.effectsA11y'), style: AppText.caption),
          AdminSection(context.t('season.decorations')),
          for (final (i, d) in t.decorations.indexed)
            SaleebCard(
              margin: const EdgeInsets.only(bottom: 8),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: seasonDecorationKinds.contains(d.kind) ? d.kind : 'icon',
                          isExpanded: true,
                          items: [for (final x in seasonDecorationKinds) DropdownMenuItem(value: x, child: Text(context.t('season.deco.$x')))],
                          onChanged: (v) => _set(t.copyWith(decorations: [...t.decorations]..[i] = _deco(d, kind: v))),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _alignments.contains(d.alignment) ? d.alignment : 'topEnd',
                          isExpanded: true,
                          items: [for (final x in _alignments) DropdownMenuItem(value: x, child: Text(context.t('season.align.$x')))],
                          onChanged: (v) => _set(t.copyWith(decorations: [...t.decorations]..[i] = _deco(d, alignment: v))),
                        ),
                      ),
                      IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => _set(t.copyWith(decorations: [...t.decorations]..removeAt(i)))),
                    ],
                  ),
                  if (d.kind == 'icon' || d.kind == 'pattern' || d.kind == 'border')
                    DropdownButtonFormField<String>(
                      value: seasonIcons.containsKey(d.value) ? d.value : null,
                      isExpanded: true,
                      items: [for (final x in seasonIcons.entries) DropdownMenuItem(value: x.key, child: Row(children: [Icon(x.value, size: 18), const SizedBox(width: 8), Flexible(child: Text(x.key, overflow: TextOverflow.ellipsis))]))],
                      onChanged: (v) => _set(t.copyWith(decorations: [...t.decorations]..[i] = _deco(d, value: v))),
                    ),
                  if (d.kind == 'image')
                    Row(
                      children: [
                        if (d.value.isNotEmpty) SizedBox(width: 40, height: 40, child: AppImage(d.value, fit: BoxFit.contain)),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: () async {
                            final p = await _pick();
                            if (p != null) _set(t.copyWith(decorations: [...t.decorations]..[i] = _deco(d, value: p)));
                          },
                          child: Text(context.t('season.upload')),
                        ),
                      ],
                    ),
                  _SliderRow(label: context.t('season.size'), value: d.size, min: 24, max: 160, onChanged: (v) => _set(t.copyWith(decorations: [...t.decorations]..[i] = _deco(d, size: v)))),
                  _SliderRow(label: context.t('season.opacity'), value: d.opacity, min: 0.02, max: 0.5, onChanged: (v) => _set(t.copyWith(decorations: [...t.decorations]..[i] = _deco(d, opacity: v)))),
                ],
              ),
            ),
          TextButton.icon(
            onPressed: () => _set(t.copyWith(decorations: [...t.decorations, const ThemeDecoration(kind: 'icon', value: 'auto_awesome')])),
            icon: const Icon(Icons.add),
            label: Text(context.t('season.addDecoration')),
          ),
          AdminSection(context.t('season.assets')),
          _AssetRow(
            label: context.t('season.bgImage'),
            value: t.backgroundImage,
            onPick: () async {
              final p = await _pick();
              if (p != null) _set(t.copyWith(backgroundImage: p));
            },
            onClear: () => _set(t.copyWith(clearBackground: true)),
          ),
          _AssetRow(
            label: context.t('season.bannerImage'),
            value: t.bannerImage,
            onPick: () async {
              final p = await _pick();
              if (p != null) _set(t.copyWith(bannerImage: p));
            },
            onClear: () => _set(t.copyWith(clearBanner: true)),
          ),
          AdminSection(context.t('season.platformAssets')),
          Text(context.t('season.iconNote'), style: AppText.caption),
          const SizedBox(height: 6),
          for (final k in _platformKeys)
            _AssetRow(
              label: context.t('season.pa.$k'),
              value: t.platformAssets[k],
              onPick: () async {
                final p = await _pick();
                if (p != null) _set(t.copyWith(platformAssets: {...t.platformAssets, k: p}));
              },
              onClear: () => _set(t.copyWith(platformAssets: {...t.platformAssets}..remove(k))),
            ),
          const SizedBox(height: 24),
        ],
      ),
      ),
    );
  }

  ThemeDecoration _deco(ThemeDecoration d, {String? kind, String? alignment, String? value, double? size, double? opacity}) => ThemeDecoration(
    kind: kind ?? d.kind,
    value: value ?? (kind != null && kind != d.kind ? (kind == 'pattern' || kind == 'border' || kind == 'icon' ? 'auto_awesome' : '') : d.value),
    alignment: alignment ?? d.alignment,
    size: size ?? d.size,
    opacity: opacity ?? d.opacity,
    color: d.color,
  );

  ThemeEffect _fx(ThemeEffect e, {String? type, String? value}) => ThemeEffect(
    type: type ?? e.type,
    intensity: e.intensity,
    speed: e.speed,
    color: e.color,
    value: value ?? (type == 'icons' && e.value == null ? 'auto_awesome' : e.value),
  );
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({required this.label, required this.value, required this.min, required this.max, required this.onChanged, this.divisions});

  final String label;
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    final slider = Slider(value: value.clamp(min, max), min: min, max: max, divisions: divisions, activeColor: AppColors.wine, onChanged: onChanged);
    return LayoutBuilder(
      builder: (context, box) {
        // Narrow phones and large text: label above the slider (no clipping).
        if (box.maxWidth < 300 * scale) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(padding: const EdgeInsetsDirectional.only(start: 4, top: 4), child: Text(label, style: AppText.caption)),
              slider,
            ],
          );
        }
        return Row(
          children: [
            SizedBox(width: (100 * scale).clamp(100.0, 160.0), child: Text(label, style: AppText.caption)),
            Expanded(child: slider),
          ],
        );
      },
    );
  }
}

/// One palette slot: swatch, slot name and hex field. Stacks on narrow screens
/// and large text so the field never squeezes the label.
class _PaletteRow extends StatelessWidget {
  const _PaletteRow({super.key, required this.name, required this.value, required this.onHex});

  final String name;
  final int? value;
  final ValueChanged<String> onHex;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    final swatch = Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: Color(value ?? 0xFFE0E0E0),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.black26),
      ),
    );
    final field = TextFormField(
      initialValue: value == null ? '' : toHex(value!),
      textDirection: TextDirection.ltr,
      decoration: const InputDecoration(isDense: true, hintText: '#RRGGBB'),
      onChanged: onHex,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: LayoutBuilder(
        builder: (context, box) {
          if (box.maxWidth < 280 * scale) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [swatch, const SizedBox(width: 10), Expanded(child: Text(name, style: AppText.caption))]),
                const SizedBox(height: 4),
                field,
              ],
            );
          }
          return Row(
            children: [
              swatch,
              const SizedBox(width: 10),
              Expanded(child: Text(name, style: AppText.caption)),
              SizedBox(width: (104 * scale).clamp(104.0, 150.0), child: field),
            ],
          );
        },
      ),
    );
  }
}

class _AssetRow extends StatelessWidget {
  const _AssetRow({required this.label, required this.value, required this.onPick, required this.onClear});

  final String label;
  final String? value;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => SaleebCard(
    margin: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (value != null && value!.isNotEmpty) SizedBox(width: 44, height: 44, child: AppImage(value!, fit: BoxFit.cover)) else const SizedBox(width: 44, height: 44, child: Icon(Icons.image_outlined)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppText.body),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 4,
                children: [
                  TextButton(onPressed: onPick, child: Text(context.t('season.upload'))),
                  if (value != null && value!.isNotEmpty) IconButton(icon: const Icon(Icons.close), tooltip: context.t('common.delete'), onPressed: onClear),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
