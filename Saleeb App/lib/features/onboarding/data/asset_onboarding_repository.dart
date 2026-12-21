import 'package:dio/dio.dart';
import 'package:saleeb_app/core/assets/shipped_json.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/onboarding/domain/onboarding_config.dart';
import 'package:saleeb_app/features/onboarding/domain/onboarding_repository.dart';

/// First-run onboarding pages on `api/v1/onboarding`.
///
/// [published] reads the app-wide published config (no sign-in needed) and,
/// as the interface requires ("always usable"), falls back to the shipped
/// default pages (`assets/content/onboarding/onboarding_config.json`) when
/// nothing was published or the server cannot be reached: first run must
/// never be blocked. The editor (draft / save / publish / discard / reset) is
/// administrator-only on the server and reports real failures.
class AssetOnboardingRepository implements OnboardingRepository {
  const AssetOnboardingRepository(this._loader, this._dio);

  final ShippedJson _loader;
  final Dio _dio;

  static const assetPath = 'assets/content/onboarding/onboarding_config.json';

  Future<OnboardingConfig> _shipped() async => OnboardingConfig.fromJson(await _loader.loadMap(assetPath));

  @override
  Future<Result<OnboardingConfig>> published() async {
    try {
      final r = await _dio.get<Map<String, dynamic>>('onboarding');
      if (r.statusCode == 200 && r.data != null) return Result.ok(OnboardingConfig.fromJson(r.data!));
    } on Object {
      // offline / server down: the built-in pages keep first run working
    }
    try {
      return Result.ok(await _shipped());
    } on Object catch (e) {
      return Result.err(UnexpectedFailure(e));
    }
  }

  @override
  Future<Result<OnboardingDraft>> draft(AppUser actor) async {
    try {
      final r = await _dio.get<Map<String, dynamic>>('onboarding/draft');
      if (r.statusCode == 200 && r.data != null) {
        return Result.ok(OnboardingDraft(config: OnboardingConfig.fromJson((r.data!['config'] as Map).cast<String, dynamic>()), hasChanges: r.data!['hasChanges'] == true));
      }
      return Result.ok(OnboardingDraft(config: await _shipped(), hasChanges: false));
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }

  Future<Result<void>> _do(Future<void> Function() body) async {
    try {
      await body();
      return const Result.ok(null);
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }

  @override
  Future<Result<void>> saveDraft(AppUser actor, OnboardingConfig config) => _do(() => _dio.put<void>('onboarding/draft', data: config.toJson()));

  @override
  Future<Result<void>> publish(AppUser actor) => _do(() => _dio.post<void>('onboarding/publish'));

  @override
  Future<Result<void>> discardDraft(AppUser actor) => _do(() => _dio.delete<void>('onboarding/draft'));

  @override
  Future<Result<void>> resetToDefault(AppUser actor) => _do(() => _dio.post<void>('onboarding/reset'));
}
