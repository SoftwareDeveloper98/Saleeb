import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';

/// Frames a management screen for either entry point:
/// the web dashboard (`embedded: true`, drawn inside the dashboard shell) or
/// the phone's management tools (a full page with a back button). The screen
/// itself, its repositories and its permission checks are identical.
class ManagementFrame extends StatelessWidget {
  const ManagementFrame({required this.title, required this.embedded, required this.child, this.actions = const [], super.key});

  final String title;
  final bool embedded;
  final Widget child;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    if (!embedded) {
      return SaleebPage(
        title: title,
        onBack: () => context.canPop() ? context.pop() : context.go(AppRoutes.staffTools),
        child: child,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [Expanded(child: Text(title, style: AppText.h1)), ...actions]),
        const SizedBox(height: 12),
        Expanded(child: child),
      ],
    );
  }
}

/// Small status chip used by the management lists.
class StatusChip extends StatelessWidget {
  const StatusChip(this.label, this.color, {super.key});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
    decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(20)),
    child: Text(label, style: AppText.caption.copyWith(color: color, fontWeight: FontWeight.w700)),
  );
}

String formatWhen(BuildContext context, DateTime d) {
  final l = MaterialLocalizations.of(context);
  return '${l.formatMediumDate(d)} · ${l.formatTimeOfDay(TimeOfDay.fromDateTime(d))}';
}

extension ManagementL10n on BuildContext {
  String get langCode => isArabic ? 'ar' : 'en';
}
