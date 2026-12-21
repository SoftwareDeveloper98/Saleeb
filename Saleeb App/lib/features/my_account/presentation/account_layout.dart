import 'package:flutter/material.dart';
import 'package:saleeb_app/features/my_account/domain/my_account_core.dart';

/// Arranges the My Account page from a configured section list. The real page
/// and the admin preview use this SAME widget, so what the admin previews is
/// what the student gets. Mobile = one column; wide (web) = a header across the
/// top and two balanced columns, with the configured order kept top to bottom.
class AccountPageBody extends StatelessWidget {
  const AccountPageBody({required this.header, required this.sections, required this.sectionBuilder, this.footer, this.wideFrom = 760, this.maxWidth = 1100, super.key});

  final Widget header;
  final List<ProfileSection> sections;
  final Widget Function(ProfileSection) sectionBuilder;
  final Widget? footer;
  final double wideFrom;
  final double maxWidth;

  /// Rough height of each card, only used to balance the two web columns.
  static int weight(ProfileSection s) => switch (s) {
    ProfileSection.basicInfo => 3,
    ProfileSection.attendance => 4,
    ProfileSection.wallet => 3,
    ProfileSection.achievements => 4,
    ProfileSection.confession => 2,
    ProfileSection.talents => 2,
    ProfileSection.friends => 3,
    ProfileSection.offers => 2,
  };

  /// Splits [sections] into two columns, each section going to the shorter
  /// column, so the order read down the page follows the configuration.
  static (List<ProfileSection>, List<ProfileSection>) split(List<ProfileSection> sections) {
    final a = <ProfileSection>[];
    final b = <ProfileSection>[];
    var wa = 0;
    var wb = 0;
    for (final s in sections) {
      if (wa <= wb) {
        a.add(s);
        wa += weight(s);
      } else {
        b.add(s);
        wb += weight(s);
      }
    }
    return (a, b);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth >= wideFrom;
        Widget column(List<ProfileSection> list) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [for (final s in list) Padding(padding: const EdgeInsets.only(bottom: 14), child: sectionBuilder(s))],
        );
        final body = wide
            ? () {
                final (a, b) = split(sections);
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [Expanded(child: column(a)), const SizedBox(width: 16), Expanded(child: column(b))],
                );
              }()
            : column(sections);
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: wide ? maxWidth : 640),
            child: ListView(
              padding: EdgeInsets.fromLTRB(wide ? 24 : 16, 0, wide ? 24 : 16, 24),
              children: [header, const SizedBox(height: 14), body, ?footer],
            ),
          ),
        );
      },
    );
  }
}
