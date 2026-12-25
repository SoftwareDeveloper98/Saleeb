import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/theme/saleeb_palette.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_design.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';
import 'package:saleeb_app/core/widgets/user_avatar.dart';

/// One tappable row in the menu.
class HubItem {
  const HubItem({required this.icon, required this.label, required this.onTap, this.tint});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? tint;
}

/// A labelled group. [shortcuts] renders as a horizontal icon rail,
/// the way Facebook pins frequent destinations above the full menu.
class HubSection {
  const HubSection({required this.items, this.title, this.shortcuts = false});

  final String? title;
  final List<HubItem> items;
  final bool shortcuts;
}

/// Facebook-style menu: profile, search, shortcut rail, then grouped rows.
class MenuHub extends StatefulWidget {
  const MenuHub({required this.sections, this.showProfile = false, this.onLogout, super.key});

  final List<HubSection> sections;
  final bool showProfile;
  final VoidCallback? onLogout;

  @override
  State<MenuHub> createState() => _MenuHubState();
}

class _MenuHubState extends State<MenuHub> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  List<Color> get _palette => [AppColors.wine, AppColors.purple, AppColors.info, AppColors.success];

  Color _tint(HubItem item, int index) => item.tint ?? _palette[index % _palette.length];

  @override
  Widget build(BuildContext context) {
    final q = _query.text.trim().toLowerCase();
    final searching = q.isNotEmpty;
    final shortcuts = [for (final s in widget.sections) if (s.shortcuts) ...s.items];
    final groups = <HubSection>[
      for (final s in widget.sections)
        if (!s.shortcuts)
          HubSection(
            title: s.title,
            items: [for (final item in s.items) if (!searching || item.label.toLowerCase().contains(q)) item],
          ),
    ].where((s) => s.items.isNotEmpty).toList();
    final shortcutHits = searching ? [for (final item in shortcuts) if (item.label.toLowerCase().contains(q) && groups.every((g) => g.items.every((i) => i.label != item.label))) item] : const <HubItem>[];

    // Center the hub on tablets and web windows so rows stay readable.
    final viewport = MediaQuery.sizeOf(context).width;
    final side = viewport > 820 ? (viewport - 760) / 2 : AppSpace.lg;
    return ListView(
      padding: EdgeInsets.fromLTRB(side, 0, side, AppSpace.xl),
      children: [
        if (widget.showProfile) ...[
          const _ProfileCard(),
          const SizedBox(height: AppSpace.md),
        ],
        TextField(
          controller: _query,
          onChanged: (_) => setState(() {}),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: context.t('more.search'),
            prefixIcon: const Icon(Icons.search_rounded),
            filled: true,
            fillColor: AppColors.card,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadii.pill), borderSide: BorderSide.none),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadii.pill),
              borderSide: BorderSide(color: AppColors.wine.withValues(alpha: 0.12)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadii.pill),
              borderSide: BorderSide(color: AppColors.wine.withValues(alpha: 0.7)),
            ),
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        if (!searching && shortcuts.isNotEmpty) ...[
          _SectionLabel(context.t('more.shortcuts')),
          SizedBox(
            height: 108,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: shortcuts.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpace.md),
              itemBuilder: (context, i) => _Shortcut(item: shortcuts[i], tint: _tint(shortcuts[i], i)),
            ),
          ),
          const SizedBox(height: AppSpace.lg),
        ],
        if (searching && shortcutHits.isNotEmpty) _GroupCard(items: shortcutHits, tintOf: _tint),
        if (groups.isEmpty && shortcutHits.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.xl),
            child: Center(child: Text(context.t('more.empty'), style: AppText.bodyMuted)),
          ),
        for (final (i, group) in groups.indexed) ...[
          if (i > 0) const SizedBox(height: AppSpace.lg),
          if (group.title != null) _SectionLabel(group.title!),
          _GroupCard(items: group.items, tintOf: _tint),
        ],
        if (widget.onLogout != null && !searching) ...[
          const SizedBox(height: AppSpace.lg),
          _GroupCard(
            items: [HubItem(icon: Icons.logout_rounded, label: context.t('auth.logout'), tint: AppColors.danger, onTap: widget.onLogout!)],
            tintOf: (item, _) => item.tint ?? AppColors.danger,
          ),
        ],
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(start: 4, bottom: AppSpace.sm),
    child: Text(text, style: AppText.caption.copyWith(color: AppColors.purple, fontWeight: FontWeight.w800)),
  );
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard();

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    return Material(
      color: AppColors.card,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.hero),
        side: BorderSide(color: AppColors.wine.withValues(alpha: 0.10)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(AppRoutes.profile(me.id)),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.lg),
          child: Row(
            children: [
              _AvatarRing(child: UserAvatar(name: me.displayName, imagePath: me.avatar, radius: 28)),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(me.displayName, style: AppText.h2, maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Text(context.t(me.role.labelKey), style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: AppSpace.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: AppColors.wine.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(AppRadii.pill)),
                      child: Text(context.t('more.seeProfile'), style: AppText.caption.copyWith(color: AppColors.wine, fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
              DirectionalIcon(Icons.chevron_right, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

/// Soft gradient ring that lifts the profile avatar off the card.
class _AvatarRing extends StatelessWidget {
  const _AvatarRing({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: LinearGradient(
        begin: AlignmentDirectional.topStart,
        end: AlignmentDirectional.bottomEnd,
        colors: [context.palette.primaryLight, context.palette.accent],
      ),
    ),
    child: Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.card),
      child: child,
    ),
  );
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({required this.item, required this.tint});

  final HubItem item;
  final Color tint;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 76,
    child: InkWell(
      borderRadius: BorderRadius.circular(AppRadii.control),
      onTap: item.onTap,
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.card,
              shape: BoxShape.circle,
              border: Border.all(color: tint.withValues(alpha: 0.35)),
              boxShadow: [BoxShadow(color: tint.withValues(alpha: 0.16), blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: Icon(item.icon, color: tint, size: 26),
          ),
          const SizedBox(height: 6),
          Text(item.label, style: AppText.caption, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
        ],
      ),
    ),
  );
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.items, required this.tintOf});

  final List<HubItem> items;
  final Color Function(HubItem item, int index) tintOf;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.card,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadii.card),
      side: BorderSide(color: AppColors.wine.withValues(alpha: 0.08)),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        for (final (i, item) in items.indexed) ...[
          if (i > 0) Divider(height: 1, indent: 64, color: AppColors.lavender.withValues(alpha: 0.8)),
          InkWell(
            onTap: item.onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSpace.touchTarget + 12),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.md, vertical: 10),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(color: tintOf(item, i).withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
                      child: Icon(item.icon, color: tintOf(item, i), size: 22),
                    ),
                    const SizedBox(width: AppSpace.md),
                    Expanded(child: Text(item.label, style: AppText.h3, maxLines: 2, overflow: TextOverflow.ellipsis)),
                    DirectionalIcon(Icons.chevron_right, size: 20, color: AppColors.textMuted),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}
