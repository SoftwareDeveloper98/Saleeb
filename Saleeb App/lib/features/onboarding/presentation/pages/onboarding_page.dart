import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/features/onboarding/presentation/cubit/onboarding_cubit.dart';
import 'package:saleeb_app/features/onboarding/presentation/onboarding_flow.dart';
import 'package:saleeb_app/features/seasons/presentation/season_cubit.dart';

/// First-run onboarding. Pages come from the published configuration, with
/// the active season's overrides applied.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  @override
  void initState() {
    super.initState();
    context.read<OnboardingCubit>().load();
  }

  Future<void> _finish() async {
    await context.read<OnboardingCubit>().complete();
    if (mounted) context.go(AppRoutes.login);
  }

  String? _seasonId(BuildContext context) {
    try {
      return context.watch<SeasonCubit>().state.season?.id;
    } on Object {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final seasonId = _seasonId(context);
    return OnboardingScaffold(
      child: BlocBuilder<OnboardingCubit, OnboardingState>(
        builder: (context, st) {
          if (!st.loaded) return const SkeletonScreen();
          return OnboardingFlow(pages: st.config.resolve(seasonId: seasonId), settings: st.config.settings, onFinish: _finish);
        },
      ),
    );
  }
}
