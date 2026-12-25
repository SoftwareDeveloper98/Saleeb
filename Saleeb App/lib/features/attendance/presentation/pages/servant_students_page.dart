import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/layout/responsive.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/utils/arabic.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/core/widgets/state_views.dart';
import 'package:saleeb_app/core/widgets/user_avatar.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/assigned_students_cubit.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/sessions_cubit.dart';

/// Servant tab: students assigned to the servant, with search.
class ServantStudentsPage extends StatelessWidget {
  const ServantStudentsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AssignedStudentsCubit>();
    return SaleebPage(
      title: context.t('attendance.students.title'),
      subtitle: context.t('attendance.students.subtitle'),
      child: ReadableWidth(
        maxWidth: 820,
        child: Column(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: MediaQuery.sizeOf(context).width >= 1000 ? 24 : 16),
            child: TextField(
              onChanged: (q) => cubit.load(query: q),
              style: AppText.body,
              decoration: InputDecoration(
                hintText: context.t('attendance.search'),
                hintStyle: AppText.bodyMuted,
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: AppColors.wine,
                ),
                filled: true,
                fillColor: AppColors.card,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(26),
                  borderSide: BorderSide(
                    color: AppColors.gold.withValues(alpha: 0.5),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(26),
                  borderSide: BorderSide(
                    color: AppColors.gold.withValues(alpha: 0.5),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: BlocBuilder<AssignedStudentsCubit, AssignedStudentsState>(
              builder: (context, state) {
                switch (state.status) {
                  case LoadStatus.loading:
                    return const SkeletonList(itemHeight: 70);
                  case LoadStatus.failure:
                    return ErrorState(onRetry: () => cubit.load());
                  case LoadStatus.success:
                    if (state.students.isEmpty) {
                      return EmptyState(
                        icon: Icons.person_search_outlined,
                        title: context.t('attendance.noMatches'),
                      );
                    }
                    return ListView.separated(
                      padding: EdgeInsets.fromLTRB(MediaQuery.sizeOf(context).width >= 1000 ? 24 : 16, 0, MediaQuery.sizeOf(context).width >= 1000 ? 24 : 16, 24),
                      itemCount: state.students.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final s = state.students[i];
                        return SaleebCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              UserAvatar(
                                name: s.name,
                                imagePath: s.avatar,
                                radius: 24,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.name,
                                      style: AppText.h3.copyWith(fontSize: 15),
                                    ),
                                    Text(
                                      '${s.displayGradeName} • ${s.displayClassName}',
                                      style: AppText.caption,
                                    ),
                                  ],
                                ),
                              ),
                              Text(ar(i + 1), style: AppText.caption),
                            ],
                          ),
                        );
                      },
                    );
                }
              },
            ),
          ),
        ],
      ),
      ),
    );
  }
}
