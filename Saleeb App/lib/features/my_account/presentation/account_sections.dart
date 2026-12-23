import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/user_avatar.dart';
import 'package:saleeb_app/features/attendance/domain/entities/attendance_entities.dart';
import 'package:saleeb_app/features/attendance/domain/repositories/attendance_repository.dart';
import 'package:saleeb_app/features/gamification/presentation/student/gami_student_pages.dart' show AchievementsGallery;
import 'package:saleeb_app/features/my_account/domain/my_account_core.dart';
import 'package:saleeb_app/features/my_account/domain/my_account_repository.dart';
import 'package:saleeb_app/features/profile/domain/talent_catalog.dart';
import 'package:saleeb_app/features/shop/domain/shop_repository.dart';
import 'package:saleeb_app/features/shop/presentation/shop_ui.dart' show FamilyCurrencyChip;
import 'package:saleeb_app/features/shop/presentation/student/shop_page.dart' show ShopRoutes;
import 'package:saleeb_app/features/social/domain/social_domain.dart';

IconData sectionIcon(ProfileSection s) => switch (s) {
  ProfileSection.basicInfo => Icons.badge_outlined,
  ProfileSection.attendance => Icons.event_available_rounded,
  ProfileSection.wallet => Icons.account_balance_wallet_outlined,
  ProfileSection.achievements => Icons.workspace_premium_outlined,
  ProfileSection.confession => Icons.church_outlined,
  ProfileSection.talents => Icons.palette_outlined,
  ProfileSection.friends => Icons.people_alt_outlined,
  ProfileSection.offers => Icons.local_offer_outlined,
};

String sectionLabelKey(ProfileSection s) => 'acct.s.${s.id}';

/// Card frame shared by every section.
class AccountCard extends StatelessWidget {
  const AccountCard({required this.section, required this.child, this.onTap, this.trailing, super.key});

  final ProfileSection section;
  final Widget child;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => SaleebCard(
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(sectionIcon(section), color: AppColors.wine, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(context.t(sectionLabelKey(section)), style: AppText.h3)),
            ?trailing,
          ],
        ),
        const SizedBox(height: 10),
        child,
      ],
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 108, child: Text(label, style: AppText.bodyMuted)),
        Expanded(child: Text(value.isEmpty ? context.t('acct.notAdded') : value, style: value.isEmpty ? AppText.bodyMuted : AppText.h3.copyWith(fontSize: 14.5))),
      ],
    ),
  );
}

/// Builds the card of one section from REAL data. Attendance, wallet,
/// achievements and offers come from their own repositories; nothing is copied.
Widget buildAccountSection(BuildContext context, ProfileSection s, MyAccountView v, {required VoidCallback? onEdit, required VoidCallback onChanged}) {
  final l = v.layout;
  final ar = context.isArabic;
  switch (s) {
    case ProfileSection.basicInfo:
      final f = l.visibleBasicFields;
      final birth = v.birthDate == null ? '' : MaterialLocalizations.of(context).formatMediumDate(v.birthDate!);
      return AccountCard(
        section: s,
        child: Column(
          children: [
            if (f.contains('fullName')) _Row(context.t('acct.f.fullName'), v.fullName),
            if (f.contains('birthDate')) _Row(context.t('acct.f.birthDate'), birth),
            if (f.contains('stage')) _Row(context.t('acct.f.stage'), v.displayStageName),
            if (f.contains('group')) _Row(context.t('acct.f.group'), v.displayGroupName),
            if (f.contains('family')) _Row(context.t('acct.f.family'), v.displayFamilyName),
          ],
        ),
      );
    case ProfileSection.confession:
      return AccountCard(
        section: s,
        trailing: onEdit != null && (l.canEdit(AccountField.confessionFather) || l.canEdit(AccountField.confessionChurch)) ? IconButton(onPressed: onEdit, icon: const Icon(Icons.edit_outlined, size: 18)) : null,
        child: Column(children: [_Row(context.t('acct.f.confessionFather'), v.displayConfessionFather), _Row(context.t('acct.f.confessionChurch'), v.displayConfessionChurch)]),
      );
    case ProfileSection.talents:
      final names = [
        for (final id in v.talents) l.talents.where((t) => t.id == id).firstOrNull?.label(ar) ?? studentHobbyLabel(id),
      ];
      return AccountCard(
        section: s,
        trailing: onEdit != null && l.canEdit(AccountField.talents) ? IconButton(onPressed: onEdit, icon: const Icon(Icons.edit_outlined, size: 18)) : null,
        child: names.isEmpty
            ? Text(context.t('acct.noTalents'), style: AppText.bodyMuted)
            : Wrap(spacing: 8, runSpacing: 8, children: [for (final n in names) Chip(label: Text(n, style: AppText.chip), backgroundColor: AppColors.goldSoft, side: BorderSide(color: AppColors.gold.withValues(alpha: 0.6)))]),
      );
    case ProfileSection.attendance:
      return _AttendanceCard(studentId: v.studentId);
    case ProfileSection.wallet:
      return _WalletCard(showTransactions: l.walletTransactions);
    case ProfileSection.achievements:
      return AccountCard(section: s, child: AchievementsGallery(studentId: v.studentId, title: false));
    case ProfileSection.friends:
      return _FriendsCard(studentId: v.studentId, onChanged: onChanged);
    case ProfileSection.offers:
      return const _OffersCard();
  }
}

// ───────────────────────────── attendance (existing Attendance feature)

class _AttendanceCard extends StatefulWidget {
  const _AttendanceCard({required this.studentId});

  final String studentId;

  @override
  State<_AttendanceCard> createState() => _AttendanceCardState();
}

class _AttendanceCardState extends State<_AttendanceCard> {
  List<StudentAttendanceEntry>? _items;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    sl<AttendanceRepository>().getStudentHistory(widget.studentId).then((r) {
      if (!mounted) return;
      setState(() {
        _items = r.valueOrNull;
        _failed = r.isErr;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    Widget body;
    if (_failed) {
      body = Text(context.t('state.errorMsg'), style: AppText.bodyMuted);
    } else if (items == null) {
      body = const SkeletonScreen(count: 1, itemHeight: 56, padding: EdgeInsets.all(8));
    } else {
      final present = items.where((e) => e.status == AttendanceStatus.present || e.status == AttendanceStatus.late).length;
      final absent = items.where((e) => e.status == AttendanceStatus.absent).length;
      final n = context.l10n.number;
      final pct = items.isEmpty ? 0 : (present * 100 / items.length).round();
      final recent = [...items]..sort((a, b) => b.session.scheduledAt.compareTo(a.session.scheduledAt));
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _Stat(n(present), context.t('acct.att.present'), AppColors.success),
              _Stat(n(absent), context.t('acct.att.absent'), AppColors.danger),
              _Stat('${n(pct)}%', context.t('acct.att.rate'), AppColors.wine),
            ],
          ),
          const SizedBox(height: 8),
          for (final e in recent.take(4))
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(e.session.title, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(MaterialLocalizations.of(context).formatMediumDate(e.session.scheduledAt), style: AppText.caption),
              trailing: Text(context.t('acct.att.${e.status.name}'), style: AppText.chip.copyWith(color: e.status == AttendanceStatus.absent ? AppColors.danger : AppColors.success)),
            ),
        ],
      );
    }
    return AccountCard(section: ProfileSection.attendance, onTap: () => context.pushGuarded(AppRoutes.attendanceHistory), trailing: const DirectionalIcon(Icons.chevron_right), child: body);
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label, this.color);

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(value, style: AppText.h2.copyWith(color: color)),
        Text(label, style: AppText.caption),
      ],
    ),
  );
}

// ───────────────────────────── wallet (existing Shop / Wallet)

class _WalletCard extends StatefulWidget {
  const _WalletCard({required this.showTransactions});

  final bool showTransactions;

  @override
  State<_WalletCard> createState() => _WalletCardState();
}

class _WalletCardState extends State<_WalletCard> {
  WalletView? _wallet;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final r = await sl<ShopRepository>().wallet(context.me);
      if (!mounted) return;
      setState(() {
        _wallet = r.valueOrNull;
        _failed = r.isErr;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final w = _wallet;
    Widget body;
    if (_failed) {
      body = Text(context.t('state.errorMsg'), style: AppText.bodyMuted);
    } else if (w == null) {
      body = const SkeletonScreen(count: 1, itemHeight: 56, padding: EdgeInsets.all(8));
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The currency name, icon and look come from the student's own family.
          Center(child: FamilyCurrencyChip(amount: w.balance, user: context.me, large: true, onTap: () => context.pushGuarded(ShopRoutes.wallet))),
          if (widget.showTransactions && w.transactions.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (final t in w.transactions.take(4))
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(t.reason, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(MaterialLocalizations.of(context).formatMediumDate(t.at), style: AppText.caption),
                trailing: Text('${t.amount > 0 ? '+' : ''}${context.l10n.number(t.amount)}', style: AppText.chip.copyWith(color: t.amount >= 0 ? AppColors.success : AppColors.danger)),
              ),
          ],
        ],
      );
    }
    return AccountCard(section: ProfileSection.wallet, child: body);
  }
}

// ───────────────────────────── friends

class _FriendsCard extends StatefulWidget {
  const _FriendsCard({required this.studentId, required this.onChanged});

  final String studentId;
  final VoidCallback onChanged;

  @override
  State<_FriendsCard> createState() => _FriendsCardState();
}

class _FriendsCardState extends State<_FriendsCard> {
  FriendsOverview? _o;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final r = await sl<SocialRepository>().overview(context.me);
    if (mounted) setState(() => _o = r.valueOrNull);
  }

  @override
  Widget build(BuildContext context) {
    final o = _o;
    final n = context.l10n.number;
    return AccountCard(
      section: ProfileSection.friends,
      trailing: const DirectionalIcon(Icons.chevron_right),
      onTap: () async {
        await context.pushGuarded(AppRoutes.friends);
        if (!mounted) return;
        _load();
        widget.onChanged();
      },
      child: o == null
          ? const SkeletonScreen(count: 1, itemHeight: 56, padding: EdgeInsets.all(8))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('${n(o.friends.length)} ${context.t('social.friends')}', style: AppText.body),
                if (o.incoming.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(context.t('acct.pendingRequests', {'n': n(o.incoming.length)}), style: AppText.caption.copyWith(color: AppColors.wine))),
                const SizedBox(height: 8),
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [for (final p in o.friends.take(8)) Padding(padding: const EdgeInsetsDirectional.only(end: 6), child: UserAvatar(name: p.displayName, imagePath: p.avatar, radius: 19))],
                  ),
                ),
              ],
            ),
    );
  }
}

// ───────────────────────────── offers (existing Offers / Shop)

class _OffersCard extends StatefulWidget {
  const _OffersCard();

  @override
  State<_OffersCard> createState() => _OffersCardState();
}

class _OffersCardState extends State<_OffersCard> {
  List<DashOffer>? _offers;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // Only offers that are active right now for the student's own family.
      final r = await sl<ShopRepository>().dashboardOffers(context.me);
      if (mounted) setState(() => _offers = r.valueOrNull ?? const []);
    });
  }

  @override
  Widget build(BuildContext context) {
    final o = _offers;
    final ar = context.isArabic;
    return AccountCard(
      section: ProfileSection.offers,
      trailing: const DirectionalIcon(Icons.chevron_right),
      onTap: () => context.pushGuarded(AppRoutes.offers),
      child: o == null
          ? const SkeletonScreen(count: 1, itemHeight: 56, padding: EdgeInsets.all(8))
          : Row(
              children: [
                Icon(Icons.local_fire_department_rounded, color: AppColors.gold, size: 34),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    o.isEmpty ? context.t('acct.offers.none') : context.t('acct.offers.some', {'n': context.l10n.number(o.length), 'title': ar ? o.first.offer.titleAr : o.first.offer.titleEn}),
                    style: AppText.body,
                  ),
                ),
              ],
            ),
    );
  }
}
