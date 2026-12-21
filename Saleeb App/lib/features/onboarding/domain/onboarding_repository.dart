import 'package:equatable/equatable.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/onboarding/domain/onboarding_config.dart';

class OnboardingDraft extends Equatable {
  const OnboardingDraft({required this.config, required this.hasChanges});

  final OnboardingConfig config;
  final bool hasChanges;

  @override
  List<Object?> get props => [config, hasChanges];
}

abstract interface class OnboardingRepository {
  /// What users see. Always usable: falls back to the shipped default when
  /// nothing was published or the stored data is broken.
  Future<Result<OnboardingConfig>> published();

  Future<Result<OnboardingDraft>> draft(AppUser actor);

  Future<Result<void>> saveDraft(AppUser actor, OnboardingConfig config);

  Future<Result<void>> publish(AppUser actor);

  Future<Result<void>> discardDraft(AppUser actor);

  Future<Result<void>> resetToDefault(AppUser actor);
}
