import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/user_avatar.dart';
import 'package:saleeb_app/features/dashboard/presentation/widgets/dash_widgets.dart';
import 'package:saleeb_app/features/gamification/domain/gami_core.dart';
import 'package:saleeb_app/features/gamification/domain/gami_repository.dart';
import 'package:saleeb_app/features/shop/presentation/shop_ui.dart' show cairoStamp, failText;

String gamiFail(BuildContext c, Failure f) => failText(c, f);

/// The icons an achievement or category may use (keys are stored in JSON).
const gamiIcons = <String, IconData>{
  'emoji_events': Icons.emoji_events_rounded,
  'military_tech': Icons.military_tech_rounded,
  'workspace_premium': Icons.workspace_premium_rounded,
  'star': Icons.star_rounded,
  'menu_book': Icons.menu_book_rounded,
  'church': Icons.church_rounded,
  'self_improvement': Icons.self_improvement_rounded,
  'volunteer_activism': Icons.volunteer_activism_rounded,
  'school': Icons.school_rounded,
  'favorite': Icons.favorite_rounded,
  'groups': Icons.groups_rounded,
  'auto_awesome': Icons.auto_awesome_rounded,
  'thumb_up': Icons.thumb_up_rounded,
  'verified': Icons.verified_rounded,
  'celebration': Icons.celebration_rounded,
  'bolt': Icons.bolt_rounded,
  'shield': Icons.shield_rounded,
  'local_fire_department': Icons.local_fire_department_rounded,
};

IconData gamiIcon(String key) => gamiIcons[key] ?? Icons.star_rounded;

const gamiPalette = <int>[0xFFC9A24B, 0xFFE0A100, 0xFF7B1E3A, 0xFF2E7D32, 0xFF1E88E5, 0xFF6A1B9A, 0xFFD84315, 0xFF00897B];

Color statusColor(GStatus s) => switch (s) {
  GStatus.active => AppColors.success,
  GStatus.scheduled => AppColors.info,
  GStatus.paused => AppColors.warning,
  GStatus.draft => AppColors.textMuted,
  GStatus.completed => AppColors.purple,
  GStatus.expired || GStatus.cancelled => AppColors.danger,
  GStatus.archived => AppColors.textMuted,
};

Color myStateColor(MyState s) => switch (s) {
  MyState.completed => AppColors.success,
  MyState.submitted || MyState.underReview => AppColors.info,
  MyState.rejected || MyState.expired || MyState.cancelled => AppColors.danger,
  MyState.joined || MyState.inProgress => AppColors.warning,
  MyState.notJoined => AppColors.textMuted,
};

Color subColor(SubStatus s) => switch (s) {
  SubStatus.approved => AppColors.success,
  SubStatus.rejected || SubStatus.cancelled => AppColors.danger,
  SubStatus.submitted || SubStatus.underReview => AppColors.info,
};

String stateLabel(BuildContext c, MyState s) => c.t('gami.my.${s.name}');

/// "13/12 17:05" in Cairo time.
String stamp(BuildContext c, DateTime t) => cairoStamp(c, t);

/// A compact "ends in 2d 4h" style text from the trusted clock.
String endsIn(BuildContext c, DateTime end, DateTime now) {
  final d = end.difference(now);
  if (d.isNegative) return c.t('gami.ended');
  final n = c.l10n.number;
  if (d.inDays >= 1) return c.t('gami.endsInDays', {'n': n(d.inDays)});
  if (d.inHours >= 1) return c.t('gami.endsInHours', {'n': n(d.inHours)});
  return c.t('gami.endsInMin', {'n': n(math.max(1, d.inMinutes))});
}

// ───────────────────────────── achievements

/// A trophy / medal / badge / icon / label / custom image, drawn rather than
/// written as text, so it feels like recognition.
class AchievementBadge extends StatelessWidget {
  const AchievementBadge({required this.achievement, this.size = 64, this.locked = false, super.key});

  final Achievement achievement;
  final double size;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final base = Color(achievement.color);
    final c = locked ? AppColors.neutral : base;
    final icon = gamiIcon(achievement.icon);
    final hasImage = achievement.kind == AchievementKind.image && (achievement.image ?? '').isNotEmpty;
    Widget core;
    switch (achievement.kind) {
      case AchievementKind.trophy:
        core = Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * 0.3),
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [c.withValues(alpha: 0.95), Color.lerp(c, AppColors.black, 0.35)!]),
            boxShadow: [BoxShadow(color: c.withValues(alpha: locked ? 0 : 0.45), blurRadius: size * 0.3, offset: Offset(0, size * 0.08))],
          ),
          child: Icon(Icons.emoji_events_rounded, color: AppColors.white, size: size * 0.58),
        );
      case AchievementKind.medal:
        core = SizedBox(
          width: size,
          height: size * 1.12,
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              Positioned(
                bottom: 0,
                child: Row(mainAxisSize: MainAxisSize.min, children: [for (final r in const [-0.25, 0.25]) Transform.rotate(angle: r, child: Container(width: size * 0.2, height: size * 0.42, color: Color.lerp(c, AppColors.black, 0.25)))]),
              ),
              Container(
                width: size * 0.86,
                height: size * 0.86,
                decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [Color.lerp(c, AppColors.white, 0.35)!, c]), border: Border.all(color: AppColors.white, width: size * 0.05)),
                child: Icon(icon, color: AppColors.white, size: size * 0.46),
              ),
            ],
          ),
        );
      case AchievementKind.badge:
        core = Container(
          width: size,
          height: size,
          decoration: BoxDecoration(shape: BoxShape.circle, color: c.withValues(alpha: 0.14), border: Border.all(color: c, width: size * 0.06)),
          child: Container(
            margin: EdgeInsets.all(size * 0.1),
            decoration: BoxDecoration(shape: BoxShape.circle, color: c),
            child: Icon(icon, color: AppColors.white, size: size * 0.46),
          ),
        );
      case AchievementKind.image:
        core = ClipOval(
          child: SizedBox(
            width: size,
            height: size,
            child: hasImage ? ColorFiltered(colorFilter: locked ? const ColorFilter.mode(AppColors.neutral, BlendMode.saturation) : const ColorFilter.mode(Colors.transparent, BlendMode.dst), child: AppImage(achievement.image!, fit: BoxFit.cover)) : Container(color: c, child: Icon(icon, color: AppColors.white, size: size * 0.5)),
          ),
        );
      case AchievementKind.icon:
        core = Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, color: c.withValues(alpha: 0.14)), child: Icon(icon, color: c, size: size * 0.55));
      case AchievementKind.label:
        core = Container(
          padding: EdgeInsets.symmetric(horizontal: size * 0.22, vertical: size * 0.14),
          decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(size)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, color: AppColors.white, size: size * 0.3), SizedBox(width: size * 0.08), Flexible(child: Text(achievement.name(context.isArabic), maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: AppText.caption.copyWith(color: AppColors.white, fontWeight: FontWeight.w800)))]),
        );
    }
    return Opacity(opacity: locked ? 0.55 : 1, child: core);
  }
}

class AchievementTile extends StatelessWidget {
  const AchievementTile({required this.achievement, this.earnedAt, this.source = '', this.onTap, super.key});

  final Achievement achievement;
  final DateTime? earnedAt;

  /// The challenge or competition that granted it.
  final String source;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ar = context.isArabic;
    return SaleebCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (achievement.kind == AchievementKind.label) const SizedBox(height: 18) else AchievementBadge(achievement: achievement, size: 64),
          if (achievement.kind == AchievementKind.label) AchievementBadge(achievement: achievement, size: 44),
          const SizedBox(height: 8),
          if (achievement.kind != AchievementKind.label) Text(achievement.name(ar), style: AppText.body.copyWith(fontWeight: FontWeight.w800), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
          if (achievement.desc(ar).isNotEmpty) Text(achievement.desc(ar), style: AppText.caption, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
          if (earnedAt != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(stamp(context, earnedAt!), style: AppText.caption.copyWith(color: AppColors.gold))),
          if (source.isNotEmpty) Text(source, style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

// ───────────────────────────── ranks

Color medalColor(int rank) => switch (rank) {
  1 => AppColors.goldDeep,
  2 => AppColors.silver,
  3 => AppColors.bronze,
  _ => AppColors.textMuted,
};

class RankMedal extends StatelessWidget {
  const RankMedal(this.rank, {this.size = 34, super.key});

  final int rank;
  final double size;

  @override
  Widget build(BuildContext context) {
    final n = context.l10n.number(rank);
    if (rank > 3) return SizedBox(width: size, child: Text(n, textAlign: TextAlign.center, style: AppText.body.copyWith(fontWeight: FontWeight.w800, color: AppColors.textMuted)));
    final c = medalColor(rank);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [Color.lerp(c, AppColors.white, 0.4)!, c]), boxShadow: [BoxShadow(color: c.withValues(alpha: 0.4), blurRadius: 8)]),
      alignment: Alignment.center,
      child: rank == 1 ? Icon(Icons.emoji_events_rounded, color: AppColors.white, size: size * 0.6) : Text(n, style: AppText.body.copyWith(color: AppColors.white, fontWeight: FontWeight.w900)),
    );
  }
}

class ChangeArrow extends StatelessWidget {
  const ChangeArrow(this.change, {super.key});

  final int? change;

  @override
  Widget build(BuildContext context) {
    final c = change;
    if (c == null) return Text(context.t('gami.new'), style: AppText.caption.copyWith(color: AppColors.info));
    if (c == 0) return Icon(Icons.remove, size: 14, color: AppColors.textMuted);
    final up = c > 0;
    return Row(mainAxisSize: MainAxisSize.min, children: [Icon(up ? Icons.arrow_drop_up_rounded : Icons.arrow_drop_down_rounded, color: up ? AppColors.success : AppColors.danger, size: 22), Text(context.l10n.number(c.abs()), style: AppText.caption.copyWith(color: up ? AppColors.success : AppColors.danger, fontWeight: FontWeight.w800))]);
  }
}

/// Top three as a podium (2 · 1 · 3). Shared places all show.
class Podium extends StatelessWidget {
  const Podium({required this.rows, super.key});

  final List<BoardRow> rows;

  @override
  Widget build(BuildContext context) {
    final top = [for (final r in rows) if (r.entry.rank <= 3 && r.entry.points > 0) r].take(3).toList();
    if (top.isEmpty) return const SizedBox.shrink();
    final order = top.length == 3 ? [top[1], top[0], top[2]] : top;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [for (final r in order) Expanded(child: _Step(row: r))],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.row});

  final BoardRow row;

  @override
  Widget build(BuildContext context) {
    final rank = row.entry.rank;
    final h = rank == 1 ? 96.0 : (rank == 2 ? 72.0 : 56.0);
    final c = medalColor(rank);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (rank == 1) Icon(Icons.emoji_events_rounded, color: c, size: 30),
        Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            Container(padding: const EdgeInsets.all(3), decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: c, width: 3)), child: UserAvatar(name: row.person.name, imagePath: row.person.avatar, radius: rank == 1 ? 34 : 28, ring: false)),
            Positioned(bottom: -10, child: RankMedal(rank, size: 26)),
          ],
        ),
        const SizedBox(height: 14),
        Text(row.person.name, style: AppText.caption.copyWith(fontWeight: FontWeight.w800), maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
        const SizedBox(height: 4),
        AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutBack,
          height: h,
          margin: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(borderRadius: const BorderRadius.vertical(top: Radius.circular(14)), gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [c, c.withValues(alpha: 0.45)])),
          alignment: Alignment.center,
          child: Text(context.l10n.number(row.entry.points), style: AppText.h3.copyWith(color: AppColors.white)),
        ),
      ],
    );
  }
}

/// The board: cards on a phone, a real table on a wide screen. [showGroup]
/// is off on cross-family boards (no private family information).
class BoardView extends StatelessWidget {
  const BoardView({required this.rows, this.showGroup = true, this.showTotal = true, this.dense = false, super.key});

  final List<BoardRow> rows;
  final bool showGroup;
  final bool showTotal;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(context.t('gami.noBoard'), style: AppText.bodyMuted)));
    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth >= 720 && !dense;
        if (!wide) {
          return Column(children: [for (final r in rows) _RowCard(row: r, showGroup: showGroup)]);
        }
        return Container(
          decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.gold.withValues(alpha: 0.35))),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(children: [
                  SizedBox(width: 56, child: Text(context.t('gami.rank'), style: AppText.caption)),
                  Expanded(flex: 3, child: Text(context.t('gami.student'), style: AppText.caption)),
                  if (showGroup) Expanded(flex: 3, child: Text(context.t('gami.group'), style: AppText.caption)),
                  SizedBox(width: 70, child: Text(context.t('gami.change'), style: AppText.caption)),
                  SizedBox(width: 90, child: Text(context.t('gami.points'), style: AppText.caption, textAlign: TextAlign.end)),
                  if (showTotal) SizedBox(width: 90, child: Text(context.t('gami.total'), style: AppText.caption, textAlign: TextAlign.end)),
                ]),
              ),
              const Divider(height: 1),
              for (final r in rows)
                Container(
                  color: r.isMe ? AppColors.gold.withValues(alpha: 0.14) : null,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(children: [
                    SizedBox(width: 56, child: Align(alignment: AlignmentDirectional.centerStart, child: RankMedal(r.entry.rank))),
                    Expanded(flex: 3, child: Row(children: [UserAvatar(name: r.person.name, imagePath: r.person.avatar, radius: 18, ring: false), const SizedBox(width: 10), Flexible(child: Text(r.person.name + (r.isMe ? ' (${context.t('gami.you')})' : ''), style: AppText.body.copyWith(fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis))])),
                    if (showGroup) Expanded(flex: 3, child: Text(r.person.groupName, style: AppText.caption, overflow: TextOverflow.ellipsis)),
                    SizedBox(width: 70, child: ChangeArrow(r.entry.change)),
                    SizedBox(width: 90, child: Text(context.l10n.number(r.entry.points), style: AppText.body.copyWith(fontWeight: FontWeight.w900, color: AppColors.wine), textAlign: TextAlign.end)),
                    if (showTotal) SizedBox(width: 90, child: Text(context.l10n.number(r.total), style: AppText.body, textAlign: TextAlign.end)),
                  ]),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _RowCard extends StatelessWidget {
  const _RowCard({required this.row, required this.showGroup});

  final BoardRow row;
  final bool showGroup;

  @override
  Widget build(BuildContext context) {
    final r = row;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: r.isMe ? AppColors.gold.withValues(alpha: 0.16) : AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: r.isMe ? AppColors.gold : AppColors.gold.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          RankMedal(r.entry.rank),
          const SizedBox(width: 10),
          UserAvatar(name: r.person.name, imagePath: r.person.avatar, radius: 20, ring: false),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.person.name + (r.isMe ? ' (${context.t('gami.you')})' : ''), style: AppText.body.copyWith(fontWeight: FontWeight.w800), overflow: TextOverflow.ellipsis),
                if (showGroup && r.person.groupName.isNotEmpty) Text(r.person.groupName, style: AppText.caption, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          ChangeArrow(r.entry.change),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(context.l10n.number(r.entry.points), style: AppText.h3.copyWith(color: AppColors.wine)),
              Text('${context.t('gami.total')} ${context.l10n.number(r.total)}', style: AppText.caption),
            ],
          ),
        ],
      ),
    );
  }
}

// ───────────────────────────── cards

class _CoverBox extends StatelessWidget {
  const _CoverBox({required this.seed, required this.icon, this.image, this.height = 92});

  final String seed;
  final IconData icon;
  final String? image;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = Color(gamiPalette[seed.hashCode.abs() % gamiPalette.length]);
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (image != null && image!.isNotEmpty) AppImage(image!, fit: BoxFit.cover) else DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color.lerp(c, AppColors.black, 0.25)!, c]))),
            if (image == null || image!.isEmpty) Positioned(right: -10, bottom: -14, child: Icon(icon, size: height * 1.1, color: AppColors.white.withValues(alpha: 0.18))),
          ],
        ),
      ),
    );
  }
}

class ChallengeCard extends StatelessWidget {
  const ChallengeCard({required this.view, required this.now, this.onTap, super.key});

  final ChallengeView view;
  final DateTime now;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = view.challenge;
    final ar = context.isArabic;
    final sc = myStateColor(view.state);
    return Container(
      decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.gold.withValues(alpha: 0.3)), boxShadow: [BoxShadow(color: AppColors.wine.withValues(alpha: 0.08), blurRadius: 12, offset: const Offset(0, 4))]),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(children: [
              _CoverBox(seed: c.categoryId + c.id, icon: Icons.flag_rounded, image: c.cover),
              PositionedDirectional(top: 8, end: 8, child: Pill('+${context.l10n.number(c.points)}', color: AppColors.gold)),
              PositionedDirectional(top: 8, start: 8, child: Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: AppColors.white.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(20)), child: Text(view.categoryName.isEmpty ? context.t('gami.challenge') : view.categoryName, style: AppText.caption.copyWith(fontWeight: FontWeight.w700)))),
            ]),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.title(ar), style: AppText.h3, maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Text(c.desc(ar), style: AppText.caption, maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 8),
                  Row(children: [
                    Icon(Icons.schedule_rounded, size: 14, color: AppColors.textMuted),
                    const SizedBox(width: 4),
                    Expanded(child: Text(view.status == GStatus.scheduled ? '${context.t('gami.startsAt')} ${stamp(context, c.start)}' : endsIn(context, c.end, now), style: AppText.caption)),
                    Pill(view.status == GStatus.scheduled && view.state == MyState.notJoined ? context.t('gami.st.scheduled') : stateLabel(context, view.state), color: sc),
                  ]),
                  if (c.achievementId != null) Padding(padding: const EdgeInsets.only(top: 6), child: Row(children: [Icon(Icons.workspace_premium_rounded, size: 14, color: AppColors.gold), const SizedBox(width: 4), Flexible(child: Text(context.t('gami.hasAchievement'), style: AppText.caption.copyWith(color: AppColors.gold, fontWeight: FontWeight.w700)))])),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CompetitionCard extends StatelessWidget {
  const CompetitionCard({required this.competition, required this.now, this.onTap, this.manager = false, super.key});

  final Competition competition;
  final DateTime now;
  final VoidCallback? onTap;
  final bool manager;

  @override
  Widget build(BuildContext context) {
    final c = competition;
    final ar = context.isArabic;
    final st = c.effectiveStatus(now);
    return Container(
      decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.gold.withValues(alpha: 0.3)), boxShadow: [BoxShadow(color: AppColors.wine.withValues(alpha: 0.08), blurRadius: 12, offset: const Offset(0, 4))]),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(children: [
              _CoverBox(seed: c.id, icon: Icons.emoji_events_rounded, image: c.cover, height: 104),
              PositionedDirectional(top: 8, end: 8, child: Pill(context.t(st.labelKey), color: statusColor(st))),
            ]),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.title(ar), style: AppText.h3, maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Text(c.desc(ar), style: AppText.caption, maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 8),
                  Wrap(spacing: 6, runSpacing: 4, children: [
                    Pill(context.t(c.scope.labelKey), color: AppColors.purple),
                    if (c.prizePoints.isNotEmpty) Pill('${context.t('gami.prizes')} ${c.prizePoints.map(context.l10n.number).join('/')}', color: AppColors.gold),
                    if (c.achievementId != null) Pill(context.t('gami.hasAchievement'), color: AppColors.success),
                  ]),
                  const SizedBox(height: 6),
                  Row(children: [Icon(Icons.schedule_rounded, size: 14, color: AppColors.textMuted), const SizedBox(width: 4), Expanded(child: Text(st == GStatus.scheduled ? '${context.t('gami.startsAt')} ${stamp(context, c.start)}' : (st == GStatus.active ? endsIn(context, c.end, now) : '${stamp(context, c.start)} ${context.l10n.inlineArrow} ${stamp(context, c.end)}'), style: AppText.caption))]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PointsSummary extends StatelessWidget {
  const PointsSummary({required this.week, required this.month, required this.total, this.familyRank, this.groupRank, this.showRanks = true, super.key});

  final int week;
  final int month;
  final int total;
  final int? familyRank;
  final int? groupRank;
  final bool showRanks;

  @override
  Widget build(BuildContext context) {
    final n = context.l10n.number;
    final foreground = AppColors.onWineGradient;
    Widget cell(String label, String value, {IconData? icon}) => Expanded(
      child: Column(children: [
        if (icon != null) Icon(icon, color: AppColors.goldLight, size: 18),
        Text(value, style: AppText.h2.copyWith(color: foreground)),
        Text(label, style: AppText.caption.copyWith(color: foreground), textAlign: TextAlign.center),
      ]),
    );
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.wineDark, AppColors.wine]), boxShadow: [BoxShadow(color: AppColors.wine.withValues(alpha: 0.3), blurRadius: 16, offset: const Offset(0, 6))]),
      child: Column(
        children: [
          Row(children: [cell(context.t('gami.thisWeek'), n(week), icon: Icons.bolt_rounded), cell(context.t('gami.thisMonth'), n(month), icon: Icons.calendar_month_rounded), cell(context.t('gami.allTime'), n(total), icon: Icons.stars_rounded)]),
          if (showRanks) ...[
            const SizedBox(height: 10),
            Row(children: [cell(context.t('gami.myFamilyRank'), familyRank == null ? '—' : '#${n(familyRank!)}'), cell(context.t('gami.myGroupRank'), groupRank == null ? '—' : '#${n(groupRank!)}')]),
          ],
        ],
      ),
    );
  }
}

// ───────────────────────────── competition map

/// The competition JOURNEY: a winding path from start to finish with
/// milestones and every student at their progress. A phone gets a tall
/// vertical path (touch friendly), the web a wide horizontal one. Tap a
/// student or a milestone for details. It never replaces the board.
class CompetitionMap extends StatefulWidget {
  const CompetitionMap({required this.rows, required this.milestones, this.showGroup = true, super.key});

  final List<BoardRow> rows;
  final List<int> milestones;
  final bool showGroup;

  @override
  State<CompetitionMap> createState() => _CompetitionMapState();
}

class _CompetitionMapState extends State<CompetitionMap> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  bool? _reduceMotion;
  String? _open;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion == reduceMotion) return;
    _reduceMotion = reduceMotion;
    if (reduceMotion) {
      _c.value = 1;
    } else {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Offset _at(double t, Size s, bool vertical) {
    const pad = 44.0;
    if (vertical) {
      final amp = (s.width / 2 - pad).clamp(30, 120).toDouble();
      return Offset(s.width / 2 + amp * math.sin(t * math.pi * 3), s.height - pad - t * (s.height - 2 * pad));
    }
    final amp = (s.height / 2 - pad).clamp(30, 110).toDouble();
    return Offset(pad + t * (s.width - 2 * pad), s.height / 2 + amp * math.sin(t * math.pi * 3));
  }

  @override
  Widget build(BuildContext context) {
    final ms = [...widget.milestones]..sort();
    final top = widget.rows.fold<int>(0, (m, r) => math.max(m, r.entry.points));
    final goal = math.max(ms.isEmpty ? 100 : ms.last, top == 0 ? 1 : top);
    final list = widget.rows.take(30).toList();
    return LayoutBuilder(
      builder: (context, c) {
        final vertical = c.maxWidth < 640;
        final size = Size(c.maxWidth, vertical ? math.max(520, 150.0 + ms.length * 100) : 380);
        // Students at the same spot fan out so nobody hides another.
        final slots = <int, int>{};
        final spots = <String, Offset>{};
        for (final r in list) {
          final t = (r.entry.points / goal).clamp(0.0, 1.0);
          final k = (t * 40).round();
          final i = slots[k] = (slots[k] ?? -1) + 1;
          final base = _at(t, size, vertical);
          final off = (i % 2 == 0 ? 1 : -1) * (i ~/ 2 + (i.isOdd ? 1 : 0)) * 30.0;
          spots[r.person.id] = vertical ? base.translate(off, 0) : base.translate(0, off);
        }
        return Container(
          height: size.height,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AppColors.blush, AppColors.white])),
          clipBehavior: Clip.antiAlias,
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final p = Curves.easeOutCubic.transform(_c.value);
              return Stack(
                children: [
                  Positioned.fill(child: CustomPaint(painter: _PathPainter(at: (t) => _at(t, size, vertical), color: AppColors.wine, gold: AppColors.gold))),
                  for (var i = 0; i < ms.length; i++) _milestone(context, ms[i], (ms[i] / goal).clamp(0.0, 1.0), size, vertical, list),
                  Positioned(left: _at(0, size, vertical).dx - 14, top: _at(0, size, vertical).dy - 14, child: _Flag(icon: Icons.play_arrow_rounded, color: AppColors.success, label: context.t('gami.start'))),
                  Positioned(left: _at(1, size, vertical).dx - 18, top: _at(1, size, vertical).dy - 18, child: _Flag(icon: Icons.emoji_events_rounded, color: AppColors.goldDeep, label: context.t('gami.finish'), big: true)),
                  for (final r in list) _avatar(context, r, spots[r.person.id]!, size, p),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _milestone(BuildContext context, int points, double t, Size size, bool vertical, List<BoardRow> rows) {
    final o = _at(t, size, vertical);
    final reached = rows.where((r) => r.entry.points >= points).length;
    return Positioned(
      left: o.dx - 16,
      top: o.dy - 16,
      child: Tooltip(
        message: '${context.l10n.number(points)} · ${context.t('gami.reached', {'n': context.l10n.number(reached)})}',
        child: Container(width: 32, height: 32, decoration: BoxDecoration(shape: BoxShape.circle, color: reached > 0 ? AppColors.gold : AppColors.white, border: Border.all(color: AppColors.gold, width: 2)), alignment: Alignment.center, child: Text(context.l10n.number(points), style: AppText.caption.copyWith(fontSize: 9, fontWeight: FontWeight.w900, color: reached > 0 ? AppColors.white : AppColors.wine))),
      ),
    );
  }

  Widget _avatar(BuildContext context, BoardRow r, Offset spot, Size size, double progress) {
    final start = _at(0, size, size.width < 640);
    final pos = Offset.lerp(start, spot, progress)!;
    final leader = r.entry.rank == 1 && r.entry.points > 0;
    final open = _open == r.person.id;
    return Positioned(
      left: pos.dx - (leader ? 24 : 19),
      top: pos.dy - (leader ? 24 : 19),
      child: GestureDetector(
        onTap: () => setState(() => _open = open ? null : r.person.id),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (open)
              Container(margin: const EdgeInsets.only(bottom: 4), padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: AppColors.wine, borderRadius: BorderRadius.circular(10)), child: Text('#${context.l10n.number(r.entry.rank)} ${r.person.name} · ${context.l10n.number(r.entry.points)}', style: AppText.caption.copyWith(color: AppColors.white))),
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(shape: BoxShape.circle, color: r.isMe ? AppColors.gold : AppColors.white, border: Border.all(color: leader ? AppColors.goldDeep : (r.isMe ? AppColors.wine : AppColors.gold.withValues(alpha: 0.6)), width: leader || r.isMe ? 3 : 1.5), boxShadow: leader ? [BoxShadow(color: AppColors.goldDeep.withValues(alpha: 0.6), blurRadius: 12)] : null),
              child: UserAvatar(name: r.person.name, imagePath: r.person.avatar, radius: leader ? 20 : 15, ring: false),
            ),
            if (leader) const Icon(Icons.emoji_events_rounded, size: 14, color: AppColors.goldDeep),
          ],
        ),
      ),
    );
  }
}

class _Flag extends StatelessWidget {
  const _Flag({required this.icon, required this.color, required this.label, this.big = false});

  final IconData icon;
  final Color color;
  final String label;
  final bool big;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: big ? 36 : 28, height: big ? 36 : 28, decoration: BoxDecoration(shape: BoxShape.circle, color: color, boxShadow: [BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 10)]), child: Icon(icon, color: AppColors.white, size: big ? 22 : 18)),
      Text(label, style: AppText.caption.copyWith(fontSize: 10, fontWeight: FontWeight.w800)),
    ],
  );
}

class _PathPainter extends CustomPainter {
  _PathPainter({required this.at, required this.color, required this.gold});

  final Offset Function(double) at;
  final Color color;
  final Color gold;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    for (var i = 0; i <= 120; i++) {
      final o = at(i / 120);
      if (i == 0) {
        path.moveTo(o.dx, o.dy);
      } else {
        path.lineTo(o.dx, o.dy);
      }
    }
    canvas.drawPath(path, Paint()..style = PaintingStyle.stroke..strokeWidth = 16..strokeCap = StrokeCap.round..color = color.withValues(alpha: 0.12));
    for (final m in path.computeMetrics()) {
      var d = 0.0;
      final dash = Paint()..style = PaintingStyle.stroke..strokeWidth = 3..strokeCap = StrokeCap.round..color = gold;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, math.min(d + 8, m.length)), dash);
        d += 16;
      }
    }
  }

  @override
  bool shouldRepaint(_PathPainter old) => old.color != color || old.gold != gold;
}

// ───────────────────────────── small helpers

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {this.action, super.key});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 18, 2, 8),
    child: Row(children: [Expanded(child: Text(text, style: AppText.h3)), ?action]),
  );
}

/// Period selector used by every board.
class PeriodChips extends StatelessWidget {
  const PeriodChips({required this.value, required this.onChanged, super.key});

  final Period value;
  final ValueChanged<Period> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    children: [for (final p in Period.values) ChoiceChip(label: Text(context.t(p.labelKey)), selected: p == value, onSelected: (_) => onChanged(p))],
  );
}
