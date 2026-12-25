import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/media/media_library.dart';
import 'package:saleeb_app/core/media/media_models.dart';
import 'package:saleeb_app/core/media/media_selector.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/app_snack.dart';
import 'package:saleeb_app/features/permissions/presentation/access_control_page.dart' show accFamilyName, accStamp;

/// The media library in the management area: browse, search, filter, add,
/// rename, replace, see where an image is used and delete unused ones.
/// It complements the normal selector; it does not replace it.
class MediaLibraryPage extends StatefulWidget {
  const MediaLibraryPage({super.key});

  @override
  State<MediaLibraryPage> createState() => _MediaLibraryPageState();
}

class _MediaLibraryPageState extends State<MediaLibraryPage> {
  final _lib = sl<MediaLibrary>();
  final _search = TextEditingController();
  MediaCategory? _cat;
  MediaSourceType? _src;

  @override
  void initState() {
    super.initState();
    _lib.addListener(_rebuild);
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _lib.removeListener(_rebuild);
    _search.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final me = context.me;
    await showMediaSelector(context, MediaFieldSpec(feature: 'library', category: _cat ?? MediaCategory.general, multiple: true, maxImages: 10, allowAnimated: true, familyId: me.familyId));
  }

  void _toast(Failure? f) {
    if (f == null) return;
    showAppSnack(context, f is ValidationFailure ? context.t(f.message) : context.t(f is UnauthorizedFailure ? 'state.unauthorizedMsg' : 'state.errorMsg'), error: true);
  }

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final items = _lib.browse(me, category: _cat, query: _search.text, source: _src);
    final canAdd = _lib.canUse(me, 'upload') || _lib.canUse(me, 'add_external_url');
    final body = DefaultTabController(
      length: _lib.canUse(me, 'manage_library') ? 2 : 1,
      child: Column(children: [
        TabBar(tabs: [Tab(text: context.t('media.library.title')), if (_lib.canUse(me, 'manage_library')) Tab(text: context.t('media.audit'))]),
        Expanded(
          child: TabBarView(children: [
            Column(children: [
              Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 4), child: TextField(controller: _search, onChanged: (_) => setState(() {}), decoration: InputDecoration(hintText: context.t('media.search'), prefixIcon: const Icon(Icons.search), isDense: true))),
              SizedBox(
                height: 44,
                child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
                  Padding(padding: const EdgeInsets.all(4), child: ChoiceChip(label: Text(context.t('media.cat.all')), selected: _cat == null, onSelected: (_) => setState(() => _cat = null))),
                  for (final c in MediaCategory.values) Padding(padding: const EdgeInsets.all(4), child: ChoiceChip(label: Text(context.t('media.cat.${c.name}')), selected: _cat == c, onSelected: (_) => setState(() => _cat = c))),
                ]),
              ),
              SizedBox(
                height: 44,
                child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
                  Padding(padding: const EdgeInsets.all(4), child: FilterChip(label: Text(context.t('media.cat.all')), selected: _src == null, onSelected: (_) => setState(() => _src = null))),
                  for (final s in MediaSourceType.values) Padding(padding: const EdgeInsets.all(4), child: FilterChip(label: Text(context.t('media.srcType.${s.name}')), selected: _src == s, onSelected: (_) => setState(() => _src = s))),
                ]),
              ),
              Expanded(
                child: items.isEmpty
                    ? Center(child: Text(context.t('media.library.empty'), style: AppText.bodyMuted))
                    : GridView.builder(
                        padding: const EdgeInsets.all(12),
                        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 170, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 0.95),
                        itemCount: items.length,
                        itemBuilder: (_, i) => _Tile(asset: items[i], onTap: () => _details(items[i])),
                      ),
              ),
            ]),
            if (_lib.canUse(me, 'manage_library')) _AuditList(entries: _lib.auditFor(me)),
          ]),
        ),
      ]),
    );
    final page = Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 0), child: Row(children: [Expanded(child: Text(context.t('media.library.title'), style: AppText.h1)), if (canAdd) FilledButton.icon(onPressed: _add, icon: const Icon(Icons.add_photo_alternate_outlined), label: Text(context.t('media.add')))])),
      Expanded(child: body),
    ]);
    if (context.findAncestorWidgetOfExactType<Scaffold>() != null) return page;
    return Scaffold(appBar: AppBar(title: Text(context.t('media.library.title'))), body: page);
  }

  Future<void> _details(MediaAsset a) async {
    final me = context.me;
    final usages = _lib.usagesFor(me, a.ref);
    final canEdit = a.source != MediaSourceType.bundled && _lib.canUse(me, 'manage_library', familyId: a.familyId) && (!a.isShared || _lib.canUse(me, 'manage_shared_assets'));
    final canReplace = a.source == MediaSourceType.uploaded && _lib.canUse(me, 'replace', familyId: a.familyId) && (!a.isShared || _lib.canUse(me, 'manage_shared_assets'));
    final canDelete = a.source != MediaSourceType.bundled && _lib.canUse(me, 'delete', familyId: a.familyId) && (!a.isShared || _lib.canUse(me, 'manage_shared_assets'));
    final name = TextEditingController(text: a.name);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.ivory,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.viewInsetsOf(ctx).bottom),
        child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            ClipRRect(borderRadius: BorderRadius.circular(16), child: SizedBox(height: 200, width: double.infinity, child: ColoredBox(color: AppColors.lavender, child: AppImage(a.ref, fit: BoxFit.contain)))),
            const SizedBox(height: 10),
            if (canEdit) TextField(controller: name, decoration: InputDecoration(labelText: context.t('media.name'), isDense: true)) else Text(a.name, style: AppText.h3),
            const SizedBox(height: 6),
            Text('${context.t('media.srcType.${a.source.name}')} · ${context.t('media.cat.${a.category.name}')} · ${a.isShared ? context.t('media.shared') : accFamilyName(a.familyId!)}', style: AppText.caption),
            if (a.bytes > 0) Text('${(a.bytes / 1024).round()} KB${a.mime == null ? '' : ' · ${a.mime}'}', style: AppText.caption),
            const SizedBox(height: 10),
            Text(context.t('media.usedIn', {'n': '${usages.length}'}), style: AppText.h3),
            for (final u in usages.take(12)) Text('• ${u.feature} / ${u.entityId}', style: AppText.caption),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 4, children: [
              if (canEdit) FilledButton(onPressed: () async { final r = await _lib.update(me, a.id, name: name.text.trim().isEmpty ? null : name.text.trim()); _toast(r.failureOrNull); if (ctx.mounted) Navigator.pop(ctx); }, child: Text(context.t('common.save'))),
              if (canReplace) OutlinedButton.icon(icon: const Icon(Icons.swap_horiz), label: Text(context.t('media.replaceFile')), onPressed: () async { Navigator.pop(ctx); await _replace(a); }),
              if (canDelete) OutlinedButton.icon(icon: const Icon(Icons.delete_outline), label: Text(context.t('media.delete')), onPressed: () async { final r = await _lib.delete(me, a.id); _toast(r.failureOrNull); if (ctx.mounted) Navigator.pop(ctx); }),
            ]),
            if (a.source == MediaSourceType.bundled) Padding(padding: const EdgeInsets.only(top: 8), child: Text(context.t('media.bundledNote'), style: AppText.caption)),
            if (canDelete && usages.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(context.t('media.err.inUse'), style: AppText.caption)),
          ]),
        ),
      ),
    );
    name.dispose();
  }

  Future<void> _replace(MediaAsset a) async {
    final me = context.me;
    final f = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (f == null || !mounted) return;
    final r = await _lib.replace(me, a.id, await f.readAsBytes(), fileName: f.name, spec: MediaFieldSpec(feature: 'library', category: a.category, allowAnimated: true, familyId: a.familyId));
    if (mounted) _toast(r.failureOrNull);
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.asset, required this.onTap});

  final MediaAsset asset;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Stack(fit: StackFit.expand, children: [
            ColoredBox(color: AppColors.lavender, child: AppImage(asset.ref, variant: ImageVariant.thumb)),
            PositionedDirectional(start: 0, end: 0, bottom: 0, child: Container(color: AppColors.black54, padding: const EdgeInsets.all(6), child: Text(asset.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption.copyWith(color: AppColors.white)))),
            PositionedDirectional(top: 6, start: 6, child: Icon(asset.source == MediaSourceType.bundled ? Icons.inventory_2_outlined : asset.source == MediaSourceType.uploaded ? Icons.cloud_done_outlined : Icons.link, size: 18, color: AppColors.white, shadows: const [Shadow(blurRadius: 4)])),
          ]),
        ),
      );
}

class _AuditList extends StatelessWidget {
  const _AuditList({required this.entries});

  final List<MediaAudit> entries;

  @override
  Widget build(BuildContext context) => entries.isEmpty
      ? Center(child: Text(context.t('media.library.empty'), style: AppText.bodyMuted))
      : ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: entries.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (_, i) {
            final e = entries[i];
            return ListTile(dense: true, leading: const Icon(Icons.history, size: 18), title: Text('${e.action} · ${e.ref.length > 40 ? '${e.ref.substring(0, 37)}...' : e.ref}'), subtitle: Text('${e.actorId} · ${accStamp(e.at)}'));
          },
        );
}
