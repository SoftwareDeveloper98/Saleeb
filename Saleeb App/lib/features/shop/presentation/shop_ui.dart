import 'package:flutter/material.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/network/api_error.dart' show ApiUnsupportedFailure;
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/animated_counter.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/family_content/domain/content_core.dart' show CairoTime;
import 'package:saleeb_app/features/shop/domain/shop_core.dart';
import 'package:saleeb_app/features/shop/domain/shop_repository.dart';

/// Icons a family can pick for its currency (plus any image path). One list so
/// the picker, the wallet, the prices and the dashboard all draw the same icon.
abstract final class CurrencyIcons {
  static const map = <String, IconData>{
    'stars': Icons.stars_rounded,
    'star': Icons.star_rounded,
    'diamond': Icons.diamond_rounded,
    'verified': Icons.verified_rounded,
    'premium': Icons.workspace_premium_rounded,
    'trophy': Icons.emoji_events_rounded,
    'favorite': Icons.favorite_rounded,
    'fire': Icons.local_fire_department_rounded,
    'bolt': Icons.bolt_rounded,
    'paid': Icons.paid_rounded,
    'savings': Icons.savings_rounded,
    'spark': Icons.auto_awesome_rounded,
    'church': Icons.church_rounded,
    'book': Icons.menu_book_rounded,
    'shield': Icons.shield_rounded,
    'eco': Icons.eco_rounded,
    'music': Icons.music_note_rounded,
    'palette': Icons.palette_rounded,
  };

  static IconData of(String key) => map[key] ?? Icons.stars_rounded;
}

Color hexColor(String hex, [Color fallback = const Color(0xFFC9A227)]) {
  final h = hex.replaceFirst('#', '');
  final v = int.tryParse(h.length == 6 ? 'FF$h' : h, radix: 16);
  return v == null ? fallback : Color(v);
}

/// The currency icon of a family: a material icon in the family's colour, or
/// an uploaded / bundled image.
class CurrencyIcon extends StatelessWidget {
  const CurrencyIcon(this.currency, {this.size = 22, super.key});

  final ShopCurrency currency;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = hexColor(currency.color);
    if (currency.isImageIcon) {
      return ClipOval(child: AppImage(currency.icon, width: size, height: size));
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: c.withValues(alpha: 0.16), border: Border.all(color: c, width: 1.4)),
      child: Icon(CurrencyIcons.of(currency.icon), size: size * 0.66, color: c),
    );
  }
}

/// "icon 100 استافرو" in the family's own format.
class CurrencyAmount extends StatelessWidget {
  const CurrencyAmount(this.currency, this.amount, {this.style, this.size = 18, this.signed = false, this.color, super.key});

  final ShopCurrency currency;
  final int amount;
  final TextStyle? style;
  final double size;
  final bool signed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ar = context.l10n.isArabic;
    final text = currency.format == CurrencyFormat.amountIcon ? context.l10n.number(amount.abs()) : currency.format_(amount.abs(), ar).replaceFirst('${amount.abs()}', context.l10n.number(amount.abs()));
    final sign = signed ? (amount > 0 ? '+' : (amount < 0 ? '-' : '')) : (amount < 0 ? '-' : '');
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CurrencyIcon(currency, size: size),
        const SizedBox(width: 6),
        Flexible(child: Text('$sign$text', style: (style ?? AppText.chip).copyWith(color: color), overflow: TextOverflow.ellipsis)),
      ],
    );
  }
}

/// The wallet pill (home header, profile, shop): the signed-in student's own
/// family currency. Until it is known it shows the plain amount.
class FamilyCurrencyChip extends StatefulWidget {
  const FamilyCurrencyChip({required this.amount, this.user, this.onTap, this.large = false, super.key});

  final int amount;
  final AppUser? user;
  final VoidCallback? onTap;
  final bool large;

  /// Per family; cleared when a manager saves the currency or the user changes.
  static final Map<String, ShopCurrency> _cache = {};

  static void invalidate() => _cache.clear();

  @override
  State<FamilyCurrencyChip> createState() => _FamilyCurrencyChipState();
}

class _FamilyCurrencyChipState extends State<FamilyCurrencyChip> {
  ShopCurrency? _currency;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(FamilyCurrencyChip old) {
    super.didUpdateWidget(old);
    if (old.user?.id != widget.user?.id) _load();
  }

  Future<void> _load() async {
    final u = widget.user;
    if (u == null || !u.isStudent) return;
    final key = u.id;
    final hit = FamilyCurrencyChip._cache[key];
    if (hit != null) {
      _currency = hit;
      return;
    }
    final r = await sl<ShopRepository>().wallet(u);
    final c = r.valueOrNull?.config.currency;
    if (c != null) FamilyCurrencyChip._cache[key] = c;
    if (mounted) setState(() => _currency = c);
  }

  @override
  Widget build(BuildContext context) {
    final c = _currency ?? const ShopCurrency(nameAr: 'استافرو', nameEn: 'Stavro');
    final style = (widget.large ? AppText.h2 : AppText.chip).copyWith(fontWeight: FontWeight.w800);
    final ar = context.l10n.isArabic;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: widget.onTap,
        child: Ink(
          padding: EdgeInsets.symmetric(horizontal: widget.large ? 16 : 12, vertical: widget.large ? 8 : 5),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [hexColor(c.color).withValues(alpha: 0.18), hexColor(c.color).withValues(alpha: 0.34)]),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: hexColor(c.color).withValues(alpha: 0.85)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CurrencyIcon(c, size: widget.large ? 30 : 24),
              const SizedBox(width: 8),
              AnimatedCounter(value: widget.amount, style: style, suffix: c.format == CurrencyFormat.amountIcon ? '' : ' ${c.name(ar, n: widget.amount)}'),
            ],
          ),
        ),
      ),
    );
  }
}

/// A short, translated reason for a failed call.
String failText(BuildContext context, Failure f) {
  if (f is ValidationFailure) return context.t(f.message);
  if (f is UnauthorizedFailure) return context.t('state.unauthorizedMsg');
  if (f is NotFoundFailure) return context.t('shop.err.notFound');
  if (f is ApiUnsupportedFailure) return context.t('state.unsupportedMsg');
  return context.t('state.errorMsg');
}

String orderStatusLabel(BuildContext c, OrderStatus s) => c.t('shop.os.${s.name}');

Color orderStatusColor(OrderStatus s) => switch (s) {
  OrderStatus.pending => const Color(0xFFB26A00),
  OrderStatus.approved => const Color(0xFF1E88E5),
  OrderStatus.ready => const Color(0xFF6A1B9A),
  OrderStatus.completed => const Color(0xFF2E7D32),
  OrderStatus.rejected || OrderStatus.cancelled || OrderStatus.expired => AppColors.danger,
};

/// "13 Dec 17:05" in Cairo time.
String cairoStamp(BuildContext c, DateTime utc) {
  final w = CairoTime.wall(utc);
  String two(int v) => '${c.l10n.number(v ~/ 10)}${c.l10n.number(v % 10)}';
  return '${c.l10n.number(w.day)}/${c.l10n.number(w.month)} ${two(w.hour)}:${two(w.minute)}';
}
