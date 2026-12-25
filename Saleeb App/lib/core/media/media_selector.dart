import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:image_picker/image_picker.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/media/media_library.dart';
import 'package:saleeb_app/core/media/media_models.dart';
import 'package:saleeb_app/core/media/media_validation.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';

/// The one media chooser for management screens: **upload**, **image URL** or
/// **existing app images**, then a preview and a confirmation.
///
/// Returns the chosen assets (one, or several when [MediaFieldSpec.multiple]),
/// or `null` when cancelled. Features store `asset.ref`. Which of the three
/// tabs appear depends on the user's `media.*` rights; the feature's own
/// permission (publishing, etc.) is checked by the feature, not here.
Future<List<MediaAsset>?> showMediaSelector(BuildContext context, MediaFieldSpec spec) {
  final wide = MediaQuery.sizeOf(context).width >= 720;
  final body = _SelectorBody(spec: spec);
  if (wide) {
    return showDialog<List<MediaAsset>>(context: context, builder: (_) => Dialog(insetPadding: const EdgeInsets.all(24), child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 760, maxHeight: 640), child: body)));
  }
  return showModalBottomSheet<List<MediaAsset>>(context: context, isScrollControlled: true, showDragHandle: true, backgroundColor: AppColors.ivory, builder: (_) => SizedBox(height: MediaQuery.sizeOf(context).height * 0.88, child: body));
}

/// Single-image convenience: the chosen reference or `null`.
Future<String?> pickManagedImage(BuildContext context, MediaFieldSpec spec) async => (await showMediaSelector(context, spec))?.firstOrNull?.ref;

class _Picked {
  _Picked(this.bytes, this.name);
  final Uint8List bytes;
  final String name;
}

class _SelectorBody extends StatefulWidget {
  const _SelectorBody({required this.spec});
  final MediaFieldSpec spec;

  @override
  State<_SelectorBody> createState() => _SelectorBodyState();
}

class _SelectorBodyState extends State<_SelectorBody> with SingleTickerProviderStateMixin {
  final MediaLibrary _lib = sl<MediaLibrary>();
  late final List<String> _tabs;
  late final TabController _tab;
  final _picked = <_Picked>[];
  final _selected = <MediaAsset>[];
  final _url = TextEditingController();
  final _search = TextEditingController();
  MediaCategory? _cat;
  String? _urlOk; // a URL whose preview loaded
  String? _error;
  bool _busy = false;

  MediaFieldSpec get spec => widget.spec;

  @override
  void initState() {
    super.initState();
    final me = context.me;
    final fam = spec.familyId ?? me.familyId;
    _tabs = [
      if (_lib.canUse(me, 'upload', familyId: fam)) 'upload',
      if (_lib.canUse(me, 'add_external_url', familyId: fam)) 'url',
      if (_lib.canUse(me, 'select_existing', familyId: fam)) 'library',
    ];
    _tab = TabController(length: _tabs.isEmpty ? 1 : _tabs.length, vsync: this);
    _tab.addListener(() => setState(() => _error = null));
    _cat = spec.category == MediaCategory.general ? null : spec.category;
  }

  @override
  void dispose() {
    _tab.dispose();
    _url.dispose();
    _search.dispose();
    super.dispose();
  }

  int get _count => _picked.length + _selected.length + (_urlOk != null ? 1 : 0);
  bool get _full => !spec.multiple && _count >= 1;

  // ------------------------------------------------------------ upload

  Future<void> _pickFiles() async {
    setState(() => _error = null);
    try {
      final picker = ImagePicker();
      final files = spec.multiple ? await picker.pickMultiImage(limit: spec.maxImages) : [?await picker.pickImage(source: ImageSource.gallery, maxWidth: spec.allowAnimated ? null : 2000, imageQuality: spec.allowAnimated ? null : 88)];
      for (final f in files) {
        final bytes = await f.readAsBytes();
        final check = MediaValidation.file(bytes, fileName: f.name, spec: spec);
        if (!check.ok) {
          setState(() => _error = context.t(check.messageKey));
          continue;
        }
        if (!spec.multiple) _picked.clear();
        _picked.add(_Picked(bytes, f.name));
      }
      if (mounted) setState(() {});
    } on Object {
      if (mounted) setState(() => _error = context.t('media.pickFailed'));
    }
  }

  // ------------------------------------------------------------ confirm

  Future<void> _confirm() async {
    final me = context.me;
    setState(() {
      _busy = true;
      _error = null;
    });
    final out = <MediaAsset>[..._selected];
    for (final p in _picked) {
      final r = await _lib.upload(me, p.bytes, fileName: p.name, spec: spec);
      final a = r.valueOrNull;
      if (a == null) return _fail(r.failureOrNull);
      out.add(a);
    }
    if (_urlOk != null) {
      final r = await _lib.addUrl(me, _urlOk!, spec: spec);
      final a = r.valueOrNull;
      if (a == null) return _fail(r.failureOrNull);
      out.add(a);
    }
    for (final a in _selected) {
      await _lib.noteSelected(me, a);
    }
    if (mounted) Navigator.of(context).pop(out);
  }

  void _fail(Failure? f) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = f is ValidationFailure ? context.t(f.message) : context.t(f is UnauthorizedFailure ? 'state.unauthorizedMsg' : 'state.errorMsg');
    });
  }

  // ------------------------------------------------------------ build

  @override
  Widget build(BuildContext context) {
    if (_tabs.isEmpty) {
      return Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(context.t('media.noRights'), style: AppText.bodyMuted, textAlign: TextAlign.center)));
    }
    final labels = {'upload': (Icons.upload_file_outlined, 'media.src.upload'), 'url': (Icons.link, 'media.src.url'), 'library': (Icons.photo_library_outlined, 'media.src.library')};
    return Column(
      children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 0), child: Align(alignment: AlignmentDirectional.centerStart, child: Text(context.t('media.chooseSource'), style: AppText.h3))),
        TabBar(controller: _tab, tabs: [for (final t in _tabs) Tab(icon: Icon(labels[t]!.$1, size: 20), text: context.t(labels[t]!.$2))]),
        Expanded(
          child: TabBarView(controller: _tab, children: [
            for (final t in _tabs)
              switch (t) {
                'upload' => _uploadTab(),
                'url' => _urlTab(),
                _ => _libraryTab(),
              },
          ]),
        ),
        if (_error != null) Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 0), child: Text(_error!, style: AppText.caption.copyWith(color: AppColors.danger))),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Expanded(child: TextButton(onPressed: _busy ? null : () => Navigator.of(context).pop(), child: Text(context.t('common.cancel')))),
            const SizedBox(width: 8),
            Expanded(flex: 2, child: PrimaryButton(label: _busy ? context.t('media.saving') : context.t('media.confirmN', {'n': '$_count'}), onPressed: _count == 0 || _busy ? null : _confirm)),
          ]),
        ),
      ],
    );
  }

  Widget _frame(Widget child) => AspectRatio(aspectRatio: spec.aspect ?? 1.6, child: ClipRRect(borderRadius: BorderRadius.circular(16), child: ColoredBox(color: AppColors.lavender, child: child)));

  Widget _uploadTab() => ListView(padding: const EdgeInsets.all(16), children: [
        Text(context.t('media.upload.hint', {'mb': '${spec.maxBytes ~/ (1024 * 1024)}'}), style: AppText.caption),
        const SizedBox(height: 10),
        SecondaryButton(label: context.t(spec.multiple ? 'media.upload.pickMany' : 'media.upload.pick'), onPressed: _full && !spec.multiple ? () {} : _pickFiles),
        const SizedBox(height: 12),
        for (final (i, p) in _picked.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Stack(children: [
              _frame(Image.memory(p.bytes, fit: BoxFit.contain)),
              PositionedDirectional(top: 6, end: 6, child: CircleAvatar(radius: 16, backgroundColor: AppColors.black54, child: IconButton(padding: EdgeInsets.zero, iconSize: 18, color: AppColors.white, icon: const Icon(Icons.close), tooltip: context.t('media.remove'), onPressed: () => setState(() => _picked.removeAt(i))))),
              PositionedDirectional(bottom: 6, start: 8, child: Text(p.name, style: AppText.caption.copyWith(color: AppColors.white, backgroundColor: AppColors.black45))),
            ]),
          ),
      ]);

  Widget _urlTab() {
    final u = _url.text.trim();
    final valid = MediaValidation.url(u);
    return ListView(padding: const EdgeInsets.all(16), children: [
      TextField(
        controller: _url,
        keyboardType: TextInputType.url,
        textDirection: TextDirection.ltr,
        decoration: InputDecoration(labelText: context.t('media.url.label'), hintText: 'https://example.com/image.jpg', prefixIcon: const Icon(Icons.link), suffixIcon: u.isEmpty ? null : IconButton(icon: const Icon(Icons.close), onPressed: () => setState(() { _url.clear(); _urlOk = null; }))),
        onChanged: (_) => setState(() => _urlOk = null),
      ),
      const SizedBox(height: 8),
      if (u.isNotEmpty && !valid.ok) Text(context.t(valid.messageKey), style: AppText.caption.copyWith(color: AppColors.danger)),
      if (u.isNotEmpty && valid.ok)
        _frame(Image.network(
          u,
          fit: BoxFit.contain,
          frameBuilder: (_, child, frame, _) {
            if (frame != null && _urlOk != u) WidgetsBinding.instance.addPostFrameCallback((_) => mounted && _url.text.trim() == u ? setState(() => _urlOk = u) : null);
            return child;
          },
          loadingBuilder: (_, child, p) => p == null ? child : const SkeletonBox(height: 200, radius: 14),
          errorBuilder: (_, _, _) => Center(child: Padding(padding: const EdgeInsets.all(16), child: Text(context.t('media.err.unreachable'), textAlign: TextAlign.center, style: AppText.caption))),
        )),
      if (_urlOk != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(context.t('media.url.ok'), style: AppText.caption.copyWith(color: AppColors.success))),
    ]);
  }

  Widget _libraryTab() {
    final me = context.me;
    final items = _lib.browse(me, category: _cat, query: _search.text, familyId: spec.familyId ?? me.familyId, allowAnimated: spec.allowAnimated);
    return Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 4), child: TextField(controller: _search, onChanged: (_) => setState(() {}), decoration: InputDecoration(hintText: context.t('media.search'), prefixIcon: const Icon(Icons.search), isDense: true))),
      SizedBox(
        height: 44,
        child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
          Padding(padding: const EdgeInsets.all(4), child: ChoiceChip(label: Text(context.t('media.cat.all')), selected: _cat == null, onSelected: (_) => setState(() => _cat = null))),
          for (final c in MediaCategory.values) Padding(padding: const EdgeInsets.all(4), child: ChoiceChip(label: Text(context.t('media.cat.${c.name}')), selected: _cat == c, onSelected: (_) => setState(() => _cat = c))),
        ]),
      ),
      Expanded(
        child: items.isEmpty
            ? Center(child: Text(context.t('media.library.empty'), style: AppText.bodyMuted))
            : GridView.builder(
                padding: const EdgeInsets.all(12),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 150, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 0.9),
                itemCount: items.length,
                itemBuilder: (_, i) {
                  final a = items[i];
                  final on = _selected.any((e) => e.id == a.id);
                  return GestureDetector(
                    onTap: () => setState(() {
                      if (on) {
                        _selected.removeWhere((e) => e.id == a.id);
                      } else {
                        if (!spec.multiple) { _selected.clear(); _picked.clear(); }
                        if (_count < (spec.multiple ? spec.maxImages : 1)) _selected.add(a);
                      }
                    }),
                    child: Container(
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: on ? AppColors.wine : Colors.transparent, width: 3)),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(11),
                        child: Stack(fit: StackFit.expand, children: [
                          AppImage(a.ref, variant: ImageVariant.thumb),
                          PositionedDirectional(start: 0, end: 0, bottom: 0, child: Container(color: AppColors.black54, padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3), child: Row(children: [
                            Icon(a.source == MediaSourceType.bundled ? Icons.inventory_2_outlined : a.source == MediaSourceType.uploaded ? Icons.cloud_done_outlined : Icons.link, size: 12, color: AppColors.white),
                            const SizedBox(width: 4),
                            Expanded(child: Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption.copyWith(color: AppColors.white, fontSize: 11))),
                          ]))),
                          if (on) const PositionedDirectional(top: 6, end: 6, child: CircleAvatar(radius: 11, backgroundColor: AppColors.white, child: Icon(Icons.check, size: 16))),
                        ]),
                      ),
                    ),
                  );
                },
              ),
      ),
    ]);
  }
}
