import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/layout/responsive.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/theme/saleeb_palette.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/core/widgets/user_avatar.dart';
import 'package:saleeb_app/features/auth/presentation/bloc/auth_bloc.dart';

class ServantProfilePage extends StatelessWidget {
  const ServantProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthBloc>().state.user;
    return SaleebPage(
      title: context.t('profile.myAccount'),
      subtitle: context.t('profile.servantAccount'),
      child: ReadableWidth(
        maxWidth: 760,
        child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          SaleebCard(
            radius: 26,
            padding: const EdgeInsets.all(20),
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [
                context.palette.primaryLight,
                context.palette.primaryDark,
              ],
            ),
            borderColor: AppColors.white.withValues(alpha: 0.18),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.white.withValues(alpha: 0.9),
                  ),
                  child: UserAvatar(
                    name: user?.displayName ?? '',
                    imagePath: user?.avatar,
                    radius: 44,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  user?.fullName ?? '',
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.h1.copyWith(color: AppColors.onWineGradient),
                ),
                Text(
                  user?.phone ?? '',
                  textAlign: TextAlign.center,
                  style: AppText.bodyMuted.copyWith(color: AppColors.onWineGradient),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SecondaryButton(
            label: context.t('qr.myQr'),
            icon: Icons.qr_code_2_rounded,
            onPressed: () => context.push(AppRoutes.userQr),
          ),
          const SizedBox(height: 14),
          SecondaryButton(
            label: context.t('social.myProfile'),
            icon: Icons.photo_library_outlined,
            onPressed: () => context.push(AppRoutes.profile(context.me.id)),
          ),
          const SizedBox(height: 14),
          SecondaryButton(
            label: context.t('settings.logout'),
            icon: Icons.logout_rounded,
            onPressed: () =>
                context.read<AuthBloc>().add(const AuthLogoutRequested()),
          ),
        ],
      ),
      ),
    );
  }
}
