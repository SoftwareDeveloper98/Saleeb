import 'package:dio/dio.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/seasons/domain/season_content.dart';
import 'package:saleeb_app/features/seasons/domain/season_models.dart';
import 'package:saleeb_app/features/seasons/domain/season_repository.dart';
import 'package:saleeb_app/features/seasons/domain/season_theme.dart';

/// The seasonal calendar, looks and words on `api/v1/seasons`. Reading is
/// public (the look applies before sign-in); every write is administrator-only
/// on the server, which also protects built-in seasons/themes and refuses to
/// delete a theme a season still uses.
class RemoteSeasonRepository implements SeasonRepository {
  RemoteSeasonRepository(this._dio);

  final Dio _dio;

  Failure _fail(Object e) => apiFailure(
    e,
    business: (api) => switch (api.code) {
      'theme_in_use' => const ValidationFailure('seasons.themeInUse'),
      _ => null,
    },
  );

  Future<Result<void>> _do(Future<void> Function() body) async {
    try {
      await body();
      return const Result.ok(null);
    } on Object catch (e) {
      return Result.err(_fail(e));
    }
  }

  @override
  Future<Result<SeasonCatalog>> load() async {
    try {
      final d = (await _dio.get<Map<String, dynamic>>('seasons')).data!;
      final seasons = [for (final j in (d['seasons'] as List)) SeasonDefinition.fromJson((j as Map).cast<String, dynamic>())];
      final themes = [for (final j in (d['themes'] as List)) SeasonTheme.fromJson((j as Map).cast<String, dynamic>())];
      final content = <String, SeasonContent>{};
      for (final j in (d['content'] as List)) {
        final c = SeasonContent.fromJson((j as Map).cast<String, dynamic>());
        content[c.seasonId] = c;
      }
      final raw = d['settings'];
      final settings = raw is Map && raw.isNotEmpty ? SeasonSettings.fromJson(raw.cast<String, dynamic>()) : const SeasonSettings();
      return Result.ok(SeasonCatalog(seasons: seasons, themes: themes, content: content, settings: settings));
    } on Object catch (e) {
      return Result.err(_fail(e));
    }
  }

  @override
  Future<Result<void>> saveSettings(AppUser actor, SeasonSettings settings) async {
    final ov = settings.override;
    if (ov != null && ov.until != null && ov.until!.isBefore(DateTime.utc(2000))) return const Result.err(ValidationFailure('seasons.badDate'));
    for (final s in settings.schedules) {
      if (s.end.isBefore(s.start)) return const Result.err(ValidationFailure('seasons.endBeforeStart'));
    }
    return _do(() => _dio.put<void>('seasons/settings', data: settings.toJson()));
  }

  @override
  Future<Result<void>> saveSeason(AppUser actor, SeasonDefinition season) async {
    if (season.nameAr.trim().isEmpty && season.nameEn.trim().isEmpty) return const Result.err(ValidationFailure('seasons.needName'));
    final r = season.rule;
    if (r.type == SeasonRuleType.range && (r.start == null || r.end == null || r.end!.isBefore(r.start!))) return const Result.err(ValidationFailure('seasons.endBeforeStart'));
    return _do(() => _dio.put<void>('seasons/seasons/${season.id}', data: season.toJson()));
  }

  @override
  Future<Result<void>> deleteSeason(AppUser actor, String id) => _do(() => _dio.delete<void>('seasons/seasons/$id'));

  @override
  Future<Result<void>> saveTheme(AppUser actor, SeasonTheme theme) async {
    if (theme.nameAr.trim().isEmpty && theme.nameEn.trim().isEmpty) return const Result.err(ValidationFailure('seasons.needName'));
    return _do(() => _dio.put<void>('seasons/themes/${theme.id}', data: theme.toJson()));
  }

  @override
  Future<Result<void>> deleteTheme(AppUser actor, String id) => _do(() => _dio.delete<void>('seasons/themes/$id'));

  @override
  Future<Result<void>> saveContent(AppUser actor, SeasonContent content) => _do(() => _dio.put<void>('seasons/content/${content.seasonId}', data: content.toJson()));

  @override
  Future<Result<void>> resetAll(AppUser actor) => _do(() => _dio.post<void>('seasons/reset'));
}
