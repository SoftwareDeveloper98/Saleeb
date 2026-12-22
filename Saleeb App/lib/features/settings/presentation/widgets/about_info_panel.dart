import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/config/app_flavor.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/l10n/translations_ar.dart';
import 'package:saleeb_app/core/l10n/translations_en.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/routing/deep_links.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_snack.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/dashboard/presentation/widgets/dash_widgets.dart';
import 'package:saleeb_app/features/settings/domain/about_info.dart';

/// Dashboard panel that manages every row of "About the application".
/// Admin only: the panel is not built for anyone else and the repository
/// refuses writes from other roles.
class AboutInfoPanel extends StatefulWidget {
  const AboutInfoPanel({super.key});

  @override
  State<AboutInfoPanel> createState() => _AboutInfoPanelState();
}

class _AboutInfoPanelState extends State<AboutInfoPanel> {
  final _repo = sl<AboutInfoRepository>();
  List<AboutEntry>? _rows;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await _repo.entries();
    if (mounted) setState(() => _rows = r);
  }

  Future<void> _run(Future<Result<void>> Function() action, String okKey) async {
    setState(() => _busy = true);
    final r = await action();
    if (!mounted) return;
    setState(() => _busy = false);
    final f = r.failureOrNull;
    showAppSnack(context, f != null ? AppDialogs.failureMessage(context, f) : context.t(okKey), error: f != null);
    await _load();
  }

  String _live(AboutEntry e) => switch (e.live) {
    AboutLive.flavor => AppFlavor.current.id,
    AboutLive.webBase => DeepLinks.webBase,
    AboutLive.none => '',
  };

  // The text a row shows today, per language, so editing starts from it.
  String _title(AboutEntry e, bool ar) {
    final t = e.title(ar);
    return t.isNotEmpty || e.titleKey.isEmpty ? t : ((ar ? arStrings : enStrings)[e.titleKey] ?? '');
  }

  String _value(AboutEntry e, bool ar) {
    final v = e.value(ar);
    if (v.isNotEmpty) return v;
    return e.live != AboutLive.none ? _live(e) : ((ar ? arStrings : enStrings)[e.valueKey] ?? '');
  }

  Future<void> _edit(AboutEntry? e) async {
    final rows = _rows!;
    final tAr = TextEditingController(text: e == null ? '' : _title(e, true));
    final tEn = TextEditingController(text: e == null ? '' : _title(e, false));
    final vAr = TextEditingController(text: e == null ? '' : _value(e, true));
    final vEn = TextEditingController(text: e == null ? '' : _value(e, false));
    Widget field(TextEditingController c, String label, {int lines = 1, bool ltr = false}) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TextField(controller: c, minLines: lines, maxLines: lines + 3, maxLength: AboutRules.maxText, textDirection: ltr ? TextDirection.ltr : null, decoration: InputDecoration(labelText: label, border: const OutlineInputBorder())),
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.t(e == null ? 'about.adm.add' : 'about.adm.edit')),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                field(tAr, ctx.t('about.adm.titleAr')),
                field(tEn, ctx.t('about.adm.titleEn'), ltr: true),
                field(vAr, ctx.t('about.adm.valueAr'), lines: 2),
                field(vEn, ctx.t('about.adm.valueEn'), lines: 2, ltr: true),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.t('common.cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.t('common.save'))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final next = e == null
        ? AboutEntry(id: 'x${DateTime.now().microsecondsSinceEpoch}', titleAr: tAr.text.trim(), titleEn: tEn.text.trim(), valueAr: vAr.text.trim(), valueEn: vEn.text.trim())
        : e.copyWith(titleAr: tAr.text.trim(), titleEn: tEn.text.trim(), valueAr: vAr.text.trim(), valueEn: vEn.text.trim());
    final list = e == null ? [...rows, next] : [for (final r in rows) r.id == e.id ? next : r];
    await _run(() => _repo.save(context.me, list), 'about.adm.saved');
  }

  Future<void> _delete(AboutEntry e) async {
    if (!await AppDialogs.confirm(context, message: context.t('about.adm.deleteConfirm'))) return;
    if (!mounted) return;
    await _run(() => _repo.save(context.me, [for (final r in _rows!) if (r.id != e.id) r]), 'about.adm.deleted');
  }

  Future<void> _move(int i, int d) async {
    final list = [..._rows!];
    final j = i + d;
    if (j < 0 || j >= list.length) return;
    list.insert(j, list.removeAt(i));
    await _run(() => _repo.save(context.me, list), 'about.adm.saved');
  }

  @override
  Widget build(BuildContext context) {
    // Admin only: nothing is shown to any other role.
    if (context.me.role != UserRole.admin) return const SizedBox.shrink();
    final rows = _rows;
    final ar = context.isArabic;
    return Panel(
      title: context.t('about.adm.title'),
      action: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextButton(onPressed: _busy ? null : () async {
            if (!await AppDialogs.confirm(context, message: context.t('about.adm.restoreConfirm'))) return;
            if (!mounted) return;
            await _run(() => _repo.restoreDefaults(context.me), 'about.adm.restored');
          }, child: Text(context.t('about.adm.restore'))),
          IconButton(tooltip: context.t('about.adm.add'), onPressed: _busy || rows == null ? null : () => _edit(null), icon: const Icon(Icons.add_circle_outline)),
        ],
      ),
      child: rows == null
          ? const SkeletonScreen()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.t('about.adm.hint'), style: AppText.caption),
                const SizedBox(height: 8),
                for (final (i, e) in rows.indexed)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(_title(e, ar), style: AppText.body.copyWith(fontWeight: FontWeight.w800)),
                    subtitle: Text(_value(e, ar), maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.caption),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(onPressed: _busy || i == 0 ? null : () => _move(i, -1), icon: const Icon(Icons.arrow_upward, size: 18)),
                        IconButton(onPressed: _busy || i == rows.length - 1 ? null : () => _move(i, 1), icon: const Icon(Icons.arrow_downward, size: 18)),
                        IconButton(tooltip: context.t('common.edit'), onPressed: _busy ? null : () => _edit(e), icon: Icon(Icons.edit_outlined, color: AppColors.wine)),
                        IconButton(tooltip: context.t('common.delete'), onPressed: _busy ? null : () => _delete(e), icon: Icon(Icons.delete_outline, color: AppColors.danger)),
                      ],
                    ),
                  ),
                if (rows.isEmpty) Text(context.t('about.adm.empty'), style: AppText.bodyMuted),
              ],
            ),
    );
  }
}
