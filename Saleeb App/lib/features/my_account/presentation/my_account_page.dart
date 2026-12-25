import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/core/widgets/state_views.dart';
import 'package:saleeb_app/core/widgets/user_avatar.dart';
import 'package:saleeb_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:saleeb_app/features/my_account/domain/my_account_repository.dart';
import 'package:saleeb_app/features/my_account/presentation/account_layout.dart';
import 'package:saleeb_app/features/my_account/presentation/account_sections.dart';
import 'package:saleeb_app/core/widgets/saleeb_refresh.dart';

/// The student's "My Account" tab. The family layout still controls which
/// cards appear and their order; bio and hobby edits are self-service while
/// protected account data remains assigned-staff managed.
class MyAccountPage extends StatefulWidget {
  const MyAccountPage({super.key});

  @override
  State<MyAccountPage> createState() => _MyAccountPageState();
}

class _MyAccountPageState extends State<MyAccountPage> {
  final _repo = sl<MyAccountRepository>();
  MyAccountView? _view;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final r = await _repo.myAccount(context.me);
    if (!mounted) return;
    setState(() {
      _view = r.valueOrNull;
      _failed = r.isErr;
    });
  }

  Future<void> _edit() async {
    final v = _view;
    if (v == null) return;
    await context.push(AppRoutes.editProfile, extra: v);
    if (mounted) {
      _load();
      context.read<AuthBloc>().add(const AuthUserRefreshed());
    }
  }

  Future<void> _editStudentProfile() async {
    await context.push(AppRoutes.studentProfilePreferences);
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final v = _view;
    final VoidCallback? onEdit = context.me.isStudent ? null : _edit;
    return SaleebPage(
      title: context.t('acct.my.title'),
      child: _failed
          ? ErrorState(onRetry: _load)
          : v == null
          ? const SkeletonList(count: 4, itemHeight: 110)
          : SaleebRefresh(
              onRefresh: _load,
              child: AccountPageBody(
                header: AccountHeader(view: v, onEdit: onEdit),
                sections: v.layout.visibleSections,
                sectionBuilder: (s) => buildAccountSection(context, s, v, onEdit: onEdit, onChanged: _load),
                footer: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Column(
                    children: [
                      if (context.me.isStudent)
                        SecondaryButton(label: context.t('acct.editBioHobbies'), icon: Icons.edit_outlined, onPressed: _editStudentProfile),
                      if (context.me.isStudent) const SizedBox(height: 10),
                      SecondaryButton(label: context.t('qr.myQr'), icon: Icons.qr_code_2_rounded, onPressed: () => context.push(AppRoutes.userQr)),
                      const SizedBox(height: 10),
                      SecondaryButton(label: context.t('auth.logout'), icon: Icons.logout_rounded, onPressed: () => context.read<AuthBloc>().add(const AuthLogoutRequested())),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.lock_outline_rounded, size: 15, color: AppColors.textMuted),
                          const SizedBox(width: 6),
                          Flexible(child: Text(context.t('acct.privacy'), style: AppText.caption)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

/// Picture, name, bio, family / stage / group, friends count and Edit.
class AccountHeader extends StatelessWidget {
  const AccountHeader({required this.view, required this.onEdit, super.key});

  final MyAccountView view;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final v = view;
    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth >= 560;
        final info = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(v.fullName, style: AppText.h1.copyWith(fontSize: wide ? 24 : 19)),
            const SizedBox(height: 4),
            Text(v.displayBio.isEmpty ? context.t('acct.bioEmpty') : v.displayBio, style: v.displayBio.isEmpty ? AppText.bodyMuted : AppText.body),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (v.familyName.isNotEmpty) _Pill(Icons.family_restroom, v.displayFamilyName),
                if (v.stageName.isNotEmpty) _Pill(Icons.school_outlined, v.displayStageName),
                if (v.groupName.isNotEmpty) _Pill(Icons.groups_2_outlined, v.displayGroupName),
                _Pill(Icons.people_alt_outlined, '${context.l10n.number(v.friendCount)} ${context.t('social.friends')}'),
              ],
            ),
          ],
        );
        final avatar = UserAvatar(name: v.displayName, imagePath: v.avatar, radius: wide ? 52 : 40);
        final edit = onEdit == null ? null : PrimaryButton(label: context.t('acct.edit'), icon: Icons.edit_outlined, dense: true, onPressed: onEdit);
        return SaleebCard(
          child: wide
              ? Row(crossAxisAlignment: CrossAxisAlignment.center, children: [avatar, const SizedBox(width: 20), Expanded(child: info), if (edit != null) SizedBox(width: 170, child: edit)])
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [avatar, const SizedBox(width: 14), Expanded(child: info)]),
                    if (edit != null) ...[const SizedBox(height: 12), edit],
                  ],
                ),
        );
      },
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: AppColors.goldSoft, borderRadius: BorderRadius.circular(20)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 14, color: AppColors.wine), const SizedBox(width: 4), Flexible(child: Text(text, style: AppText.caption.copyWith(color: AppColors.textDark), overflow: TextOverflow.ellipsis))]),
  );
}
