import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/features/org/domain/org_models.dart';

/// One selectable row of [pickOrg].
class OrgChoice {
  const OrgChoice(this.id, this.label, {this.sub = ''});

  final String id;
  final String label;
  final String sub;
}

/// Searchable single-choice dialog. Returns the chosen id (or null).
Future<String?> pickOrg(BuildContext context, {required String title, required List<OrgChoice> items, String? emptyKey}) => showDialog<String>(
  context: context,
  builder: (_) => _PickDialog(title: title, items: items, emptyKey: emptyKey ?? 'org.noCandidates'),
);

class _PickDialog extends StatefulWidget {
  const _PickDialog({required this.title, required this.items, required this.emptyKey});

  final String title;
  final List<OrgChoice> items;
  final String emptyKey;

  @override
  State<_PickDialog> createState() => _PickDialogState();
}

class _PickDialogState extends State<_PickDialog> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final shown = [for (final i in widget.items) if (_q.isEmpty || i.label.contains(_q) || i.sub.contains(_q)) i];
    return AlertDialog(
      title: Text(widget.title, style: AppText.h3),
      content: SizedBox(
        width: 420,
        height: (MediaQuery.sizeOf(context).height * 0.55)
            .clamp(220.0, 380.0)
            .toDouble(),
        child: Column(
          children: [
            if (widget.items.length > 6)
              TextField(
                onChanged: (v) => setState(() => _q = v.trim()),
                decoration: InputDecoration(hintText: context.t('org.search'), prefixIcon: const Icon(Icons.search)),
              ),
            Expanded(
              child: shown.isEmpty
                  ? Center(child: Text(context.t(widget.emptyKey), style: AppText.bodyMuted, textAlign: TextAlign.center))
                  : ListView(
                      children: [
                        for (final i in shown)
                          ListTile(
                            title: Text(i.label),
                            subtitle: i.sub.isEmpty ? null : Text(i.sub),
                            onTap: () => Navigator.of(context).pop(i.id),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(context.t('common.cancel')))],
    );
  }
}

/// Name + description form. Returns `(name, description)`.
Future<(String, String)?> askNameDescription(BuildContext context, {required String title, String name = '', String description = ''}) => showDialog<(String, String)>(
  context: context,
  builder: (_) => _NameDialog(title: title, name: name, description: description),
);

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.title, required this.name, required this.description});

  final String title;
  final String name;
  final String description;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _n = TextEditingController(text: widget.name);
  late final _d = TextEditingController(text: widget.description);

  @override
  void dispose() {
    _n.dispose();
    _d.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title, style: AppText.h3),
    content: SizedBox(
      width: 420,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(controller: _n, autofocus: true, decoration: InputDecoration(labelText: context.t('org.name'))),
          const SizedBox(height: 10),
          TextField(controller: _d, maxLines: 2, decoration: InputDecoration(labelText: context.t('org.description'))),
        ],
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(context.t('common.cancel'))),
      FilledButton(onPressed: () => Navigator.of(context).pop((_n.text.trim(), _d.text.trim())), child: Text(context.t('common.save'))),
    ],
  );
}

/// Title + message form for announcements. Returns `(title, body)`.
Future<(String, String)?> askMessage(BuildContext context, {required String title}) => showDialog<(String, String)>(
  context: context,
  builder: (_) => _MessageDialog(title: title),
);

class _MessageDialog extends StatefulWidget {
  const _MessageDialog({required this.title});

  final String title;

  @override
  State<_MessageDialog> createState() => _MessageDialogState();
}

class _MessageDialogState extends State<_MessageDialog> {
  final _t = TextEditingController();
  final _b = TextEditingController();

  @override
  void dispose() {
    _t.dispose();
    _b.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title, style: AppText.h3),
    content: SizedBox(
      width: 420,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(controller: _t, autofocus: true, decoration: InputDecoration(labelText: context.t('org.msgTitle'))),
          const SizedBox(height: 10),
          TextField(controller: _b, maxLines: 4, decoration: InputDecoration(labelText: context.t('org.msgBody'))),
        ],
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(context.t('common.cancel'))),
      FilledButton(onPressed: () => Navigator.of(context).pop((_t.text.trim(), _b.text.trim())), child: Text(context.t('org.send'))),
    ],
  );
}

/// Small coloured count chip (stats rows).
class OrgStat extends StatelessWidget {
  const OrgStat(this.icon, this.value, this.label, {super.key});

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(color: AppColors.lavender, borderRadius: BorderRadius.circular(14)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: AppColors.wine),
        const SizedBox(width: 6),
        Flexible(child: Text(value, style: AppText.h3, maxLines: 1, overflow: TextOverflow.ellipsis)),
        const SizedBox(width: 4),
        Flexible(child: Text(label, style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis)),
      ],
    ),
  );
}

Color orgStatusColor(OrgStatus s) => switch (s) {
  OrgStatus.active => AppColors.success,
  OrgStatus.inactive => AppColors.warning,
  OrgStatus.archived => AppColors.neutral,
};
