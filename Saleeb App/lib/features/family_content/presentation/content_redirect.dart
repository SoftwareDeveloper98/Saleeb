import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/features/families/domain/family_context.dart';
import 'package:saleeb_app/features/family_content/presentation/content_hub_page.dart';

/// The old `/dash/home` and `/dash/tours` entries. Content is family-owned
/// now, so they lead into the family workspace: the family the admin last
/// worked in, the manager's own family, or the family picker.
class ContentRedirect extends StatefulWidget {
  const ContentRedirect({required this.area, super.key});

  final String area;

  @override
  State<ContentRedirect> createState() => _ContentRedirectState();
}

class _ContentRedirectState extends State<ContentRedirect> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final me = context.me;
      final fam = sl<FamilyContext>().selectedFor(me) ?? me.familyId;
      context.go(fam == null ? ContentRoutes.hub : ContentRoutes.area(fam, widget.area));
    });
  }

  @override
  Widget build(BuildContext context) => const SkeletonScreen();
}
