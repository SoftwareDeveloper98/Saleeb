import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/core/storage/local_storage.dart';
import 'package:saleeb_app/features/onboarding/domain/onboarding_config.dart';
import 'package:saleeb_app/features/onboarding/domain/onboarding_repository.dart';

class OnboardingState extends Equatable {
  const OnboardingState({this.config = OnboardingConfig.empty, this.loaded = false});

  final OnboardingConfig config;
  final bool loaded;

  @override
  List<Object?> get props => [config, loaded];
}

/// Shown if the stored configuration cannot be read.
const onboardingFallback = OnboardingConfig(pages: [OnboardingPageConfig(id: 'fallback', titleAr: 'أهلاً بيك في أسرة صليب', titleEn: 'Welcome to Osret Saleeb', layout: 'textOnly', icon: 'church')]);

/// Loads the published onboarding and remembers that this device completed it.
class OnboardingCubit extends Cubit<OnboardingState> {
  OnboardingCubit(this._storage, this._repo) : super(const OnboardingState());

  final LocalStorage _storage;
  final OnboardingRepository _repo;

  Future<void> load() async {
    final r = await _repo.published();
    if (isClosed) return;
    final c = r.valueOrNull;
    emit(OnboardingState(config: c == null || !c.pages.any((p) => p.enabled) ? onboardingFallback : c, loaded: true));
  }

  Future<void> complete() => _storage.setOnboardingSeen(state.config.revision);
}
