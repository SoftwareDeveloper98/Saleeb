import 'package:flutter/material.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/media/media_library.dart';
import 'package:saleeb_app/core/media/media_models.dart';
import 'package:saleeb_app/core/media/media_selector.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';

/// A form field for ONE image: preview, source name, choose / replace / remove.
/// The value is the reference string the feature already stores.
class MediaImageField extends StatelessWidget {
  const MediaImageField({required this.label, required this.value, required this.onChanged, required this.spec, this.height = 120, super.key});

  final String label;
  final String? value;
  final ValueChanged<String?> onChanged;
  final MediaFieldSpec spec;
  final double height;

  @override
  Widget build(BuildContext context) {
    final lib = sl<MediaLibrary>();
    final me = context.me;
    final fam = spec.familyId ?? me.familyId;
    final canPick = lib.canUse(me, 'upload', familyId: fam) || lib.canUse(me, 'add_external_url', familyId: fam) || lib.canUse(me, 'select_existing', familyId: fam);
    final v = value;
    final has = v != null && v.isNotEmpty;
    final asset = has ? lib.byRef(v) : null;
    Future<void> choose() async {
      final r = await pickManagedImage(context, spec);
      if (r != null) onChanged(r);
    }

    final thumb = GestureDetector(
      onTap: canPick ? choose : null,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Container(height: height, width: height * (spec.aspect ?? 1.4), color: AppColors.lavender, child: has ? AppImage(v, fit: asset?.fit == MediaFit.contain ? BoxFit.contain : BoxFit.cover, variant: ImageVariant.small) : Icon(Icons.add_photo_alternate_outlined, color: AppColors.textMuted, size: 32)),
      ),
    );
    final info = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (has) Text(asset?.name ?? _short(v), maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.body),
      if (has) Text(context.t('media.srcType.${asset?.source.name ?? 'external'}'), style: AppText.caption),
      const SizedBox(height: 6),
      Wrap(spacing: 8, runSpacing: 4, children: [
        if (canPick) OutlinedButton.icon(onPressed: choose, icon: Icon(has ? Icons.swap_horiz : Icons.add_photo_alternate_outlined, size: 18), label: Text(context.t(has ? 'media.replace' : 'media.choose'), maxLines: 1, overflow: TextOverflow.ellipsis)),
        if (canPick && has) TextButton.icon(onPressed: () => onChanged(null), icon: const Icon(Icons.delete_outline, size: 18), label: Text(context.t('media.remove'), maxLines: 1, overflow: TextOverflow.ellipsis)),
      ]),
      if (!canPick) Text(context.t('media.noRights'), style: AppText.caption),
    ]);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: AppText.caption.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 6),
      LayoutBuilder(builder: (context, c) {
        // Side by side only when there is room; otherwise stack so nothing overflows.
        final room = c.maxWidth - height * (spec.aspect ?? 1.4) - 12;
        if (room >= 190) return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [thumb, const SizedBox(width: 12), Expanded(child: info)]);
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [thumb, const SizedBox(height: 8), info]);
      }),
    ]);
  }

  static String _short(String v) => v.length > 40 ? '${v.substring(0, 37)}...' : v;
}

/// Ordered gallery: the first image is the main one. Add, remove, replace,
/// make main and drag to reorder. Needs `media.reorder` to reorder.
class MediaGalleryField extends StatelessWidget {
  const MediaGalleryField({required this.label, required this.values, required this.onChanged, required this.spec, super.key});

  final String label;
  final List<String> values;
  final ValueChanged<List<String>> onChanged;
  final MediaFieldSpec spec;

  @override
  Widget build(BuildContext context) {
    final lib = sl<MediaLibrary>();
    final me = context.me;
    final fam = spec.familyId ?? me.familyId;
    final canAdd = lib.canUse(me, 'upload', familyId: fam) || lib.canUse(me, 'add_external_url', familyId: fam) || lib.canUse(me, 'select_existing', familyId: fam);
    final canOrder = lib.canUse(me, 'reorder', familyId: fam);

    Future<void> add() async {
      final room = spec.maxImages - values.length;
      if (room <= 0) return;
      final r = await showMediaSelector(context, MediaFieldSpec(feature: spec.feature, category: spec.category, multiple: true, maxImages: room, aspect: spec.aspect, allowAnimated: spec.allowAnimated, maxBytes: spec.maxBytes, familyId: spec.familyId));
      if (r == null || r.isEmpty) return;
      final next = [...values];
      for (final a in r) {
        if (!next.contains(a.ref)) next.add(a.ref);
      }
      onChanged(next.take(spec.maxImages).toList());
    }

    Future<void> replaceAt(int i) async {
      final r = await pickManagedImage(context, MediaFieldSpec(feature: spec.feature, category: spec.category, aspect: spec.aspect, allowAnimated: spec.allowAnimated, maxBytes: spec.maxBytes, familyId: spec.familyId));
      if (r == null || (values.contains(r) && values[i] != r)) return;
      onChanged([...values]..[i] = r);
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text(label, style: AppText.caption.copyWith(fontWeight: FontWeight.w700))),
        Text('${values.length}/${spec.maxImages}', style: AppText.caption),
      ]),
      const SizedBox(height: 6),
      SizedBox(
        height: 120,
        child: ReorderableListView.builder(
          scrollDirection: Axis.horizontal,
          buildDefaultDragHandles: canOrder,
          onReorder: (a, b) {
            if (!canOrder) return;
            final next = [...values];
            final item = next.removeAt(a);
            next.insert(b > a ? b - 1 : b, item);
            onChanged(next);
          },
          itemCount: values.length,
          footer: canAdd && values.length < spec.maxImages ? Padding(padding: const EdgeInsetsDirectional.only(start: 8), child: InkWell(onTap: add, borderRadius: BorderRadius.circular(14), child: Container(width: 100, decoration: BoxDecoration(color: AppColors.lavender, borderRadius: BorderRadius.circular(14)), child: Icon(Icons.add_photo_alternate_outlined, color: AppColors.wine, size: 30)))) : null,
          itemBuilder: (_, i) => Padding(
            key: ValueKey('${values[i]}#$i'),
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: Stack(children: [
              ClipRRect(borderRadius: BorderRadius.circular(14), child: SizedBox(width: 120, height: 120, child: AppImage(values[i], variant: ImageVariant.small))),
              if (i == 0) PositionedDirectional(top: 6, start: 6, child: Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.circular(8)), child: Text(context.t('media.main'), style: AppText.caption.copyWith(fontSize: 10, fontWeight: FontWeight.w800)))),
              if (canAdd)
                PositionedDirectional(
                  top: 2,
                  end: 2,
                  child: PopupMenuButton<String>(
                    icon: const CircleAvatar(radius: 13, backgroundColor: AppColors.black54, child: Icon(Icons.more_vert, size: 16, color: AppColors.white)),
                    onSelected: (v) {
                      switch (v) {
                        case 'main':
                          onChanged([values[i], ...values.sublist(0, i), ...values.sublist(i + 1)]);
                        case 'replace':
                          replaceAt(i);
                        case 'remove':
                          onChanged([...values]..removeAt(i));
                      }
                    },
                    itemBuilder: (_) => [
                      if (i != 0 && canOrder) PopupMenuItem(value: 'main', child: Text(context.t('media.makeMain'))),
                      PopupMenuItem(value: 'replace', child: Text(context.t('media.replace'))),
                      PopupMenuItem(value: 'remove', child: Text(context.t('media.remove'))),
                    ],
                  ),
                ),
            ]),
          ),
        ),
      ),
    ]);
  }
}
