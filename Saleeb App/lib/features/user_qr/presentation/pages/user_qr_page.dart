import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/utils/arabic.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/core/widgets/state_views.dart';
import 'package:saleeb_app/core/widgets/user_avatar.dart';
import 'package:saleeb_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:saleeb_app/features/user_qr/domain/entities/user_qr.dart';
import 'package:saleeb_app/features/user_qr/presentation/cubit/user_qr_cubit.dart';

/// Personal QR available to every signed-in role (student or staff).
class UserQrPage extends StatelessWidget {
  const UserQrPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SaleebPage(
      title: context.t('qr.title'),
      subtitle: context.t('qr.subtitle'),
      onBack: () => context.pop(),
      child: BlocBuilder<UserQrCubit, UserQrState>(
        builder: (context, state) {
          if (state.status == UserQrStatus.failure) {
            return ErrorState(
              onRetry: () => context.read<UserQrCubit>().load(),
            );
          }
          final qr = state.qr;
          if (state.status == UserQrStatus.loading || qr == null) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: SaleebCard(
                padding: const EdgeInsets.all(18),
                child: LayoutBuilder(
                  builder: (context, box) {
                    final side = (box.maxWidth - 32).clamp(120.0, 230.0).toDouble();
                    return Column(
                      children: [
                        SkeletonBox(width: side, height: side, radius: 16),
                        const SizedBox(height: 14),
                        const SkeletonBox(width: 180, height: 14, radius: 7),
                      ],
                    );
                  },
                ),
              ),
            );
          }
          final left = state.secondsLeft;
          final total = qr.validitySeconds;
          final time =
              '${ar(left ~/ 60)}:${ar((left % 60).toString().padLeft(2, '0'))}';
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              SaleebCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    _Identity(qr: qr),
                    const SizedBox(height: 16),
                    LayoutBuilder(
                      builder: (context, box) {
                        final side = (box.maxWidth - 32).clamp(120.0, 230.0).toDouble();
                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: AppColors.gold, width: 2),
                          ),
                          child: Opacity(
                            opacity: state.expired ? 0.3 : 1,
                            child: QrImageView(
                              data: qr.payload,
                              size: side,
                              backgroundColor: AppColors.white,
                              eyeStyle: const QrEyeStyle(
                                eyeShape: QrEyeShape.square,
                                color: AppColors.purple,
                              ),
                              dataModuleStyle: const QrDataModuleStyle(
                                dataModuleShape: QrDataModuleShape.square,
                                color: AppColors.purple,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: (left / total).clamp(0.0, 1.0),
                        minHeight: 8,
                        color: AppColors.gold,
                        backgroundColor: AppColors.lavender,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      state.expired
                          ? context.t('qr.expired')
                          : context.t('qr.countdown', {'time': time}),
                      style: AppText.bodyMuted,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SecondaryButton(
                label: context.t('qr.refresh'),
                icon: Icons.refresh_rounded,
                onPressed: () => context.read<UserQrCubit>().load(),
              ),
              const SizedBox(height: 14),
              SaleebCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 16,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        context.t('qr.security'),
                        style: AppText.caption,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Identity extends StatelessWidget {
  const _Identity({required this.qr});

  final UserQr qr;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthBloc>().state.user;
    final nid = (qr.nationalId ?? '').isNotEmpty
        ? qr.nationalId!
        : (user?.nationalId ?? '');
    return Column(
      children: [
        Row(
          children: [
            UserAvatar(
              name: user?.displayName.isNotEmpty == true
                  ? user!.displayName
                  : qr.fullName,
              imagePath: user?.avatar,
              radius: 26,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    qr.fullName.isEmpty ? (user?.fullName ?? '') : qr.fullName,
                    style: AppText.h2,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    context.t(qr.role.labelKey),
                    style: AppText.caption.copyWith(color: AppColors.wine),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (nid.isNotEmpty) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  context.t('qr.nationalId'),
                  style: AppText.bodyMuted,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  ar(nid),
                  textAlign: TextAlign.end,
                  style: AppText.h3.copyWith(fontSize: 15),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
