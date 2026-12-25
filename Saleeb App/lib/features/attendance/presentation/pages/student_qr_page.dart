import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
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
import 'package:saleeb_app/features/attendance/presentation/cubit/student_qr_cubit.dart';
import 'package:saleeb_app/features/auth/presentation/bloc/auth_bloc.dart';

class StudentQrPage extends StatelessWidget {
  const StudentQrPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthBloc>().state.user;
    return SaleebPage(
      title: context.t('attendance.qr.title'),
      subtitle: context.t('attendance.qr.subtitle'),
      onBack: () => context.pop(),
      child: BlocBuilder<StudentQrCubit, StudentQrState>(
        builder: (context, state) {
          if (state.status == StudentQrStatus.failure) {
            return ErrorState(
              onRetry: () => context.read<StudentQrCubit>().load(),
            );
          }
          final qr = state.qr;
          final total = qr == null
              ? 1
              : qr.expiresAt.difference(qr.issuedAt).inSeconds;
          final left = state.secondsLeft;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              SaleebCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    Row(
                      children: [
                        UserAvatar(
                          name: user?.displayName ?? '',
                          imagePath: user?.avatar,
                          radius: 28,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(user?.fullName ?? '', style: AppText.h2),
                              Text(context.t('attendance.qr.personal'), style: AppText.caption),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    LayoutBuilder(
                      builder: (context, box) {
                        // Keeps the QR inside the card on compact phones and
                        // scales it up to 230 on roomy screens.
                        final side = (box.maxWidth - 32)
                            .clamp(120.0, 230.0)
                            .toDouble();
                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: AppColors.gold, width: 2),
                          ),
                          child: qr == null
                              ? SkeletonBox(
                                  width: side,
                                  height: side,
                                  radius: 12,
                                )
                              : QrImageView(
                                  data: qr.payload,
                                  size: side,
                                  backgroundColor: AppColors.white,
                                  eyeStyle: const QrEyeStyle(
                                    eyeShape: QrEyeShape.square,
                                    color: AppColors.purple,
                                  ),
                                  dataModuleStyle:
                                      const QrDataModuleStyle(
                                        dataModuleShape:
                                            QrDataModuleShape.square,
                                        color: AppColors.purple,
                                      ),
                                ),
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: qr == null
                            ? null
                            : (left / total).clamp(0.0, 1.0),
                        minHeight: 8,
                        color: AppColors.gold,
                        backgroundColor: AppColors.lavender,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      qr == null
                          ? context.t('attendance.qr.preparing')
                          : context.t('attendance.qr.refreshIn', {
                              'time':
                                  '${ar(left ~/ 60)}:${ar((left % 60).toString().padLeft(2, '0'))}',
                            }),
                      style: AppText.bodyMuted,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SecondaryButton(
                label: context.t('attendance.qr.refresh'),
                icon: Icons.refresh_rounded,
                onPressed: () => context.read<StudentQrCubit>().load(),
              ),
              const SizedBox(height: 14),
              SaleebCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.t('attendance.qr.howTitle'), style: AppText.h3),
                    const SizedBox(height: 8),
                    _Step(number: 1, text: context.t('attendance.qr.step1')),
                    _Step(
                      number: 2,
                      text: context.t('attendance.qr.step2'),
                    ),
                    _Step(
                      number: 3,
                      text: context.t('attendance.qr.step3'),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 16,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            context.t('attendance.qr.privacy'),
                            style: AppText.caption,
                          ),
                        ),
                      ],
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

class _Step extends StatelessWidget {
  const _Step({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          CircleAvatar(
            radius: 11,
            backgroundColor: AppColors.wine,
            child: Text(
              ar(number),
              style: AppText.caption.copyWith(
                color: AppColors.white,
                fontSize: 11,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: AppText.body)),
        ],
      ),
    );
  }
}
