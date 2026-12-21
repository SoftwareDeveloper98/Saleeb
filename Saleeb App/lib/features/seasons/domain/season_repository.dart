import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/seasons/domain/season_content.dart';
import 'package:saleeb_app/features/seasons/domain/season_models.dart';
import 'package:saleeb_app/features/seasons/domain/season_resolver.dart';
import 'package:saleeb_app/features/seasons/domain/season_theme.dart';

/// Everything the season engine needs: occasions, looks, words and the
/// admin's settings.
class SeasonCatalog {
  const SeasonCatalog({required this.seasons, required this.themes, required this.content, required this.settings});

  final List<SeasonDefinition> seasons;
  final List<SeasonTheme> themes;
  final Map<String, SeasonContent> content;
  final SeasonSettings settings;

  static const empty = SeasonCatalog(seasons: [], themes: [], content: {}, settings: SeasonSettings());

  static const _fallbackTheme = SeasonTheme(id: 'default', nameAr: 'افتراضي', nameEn: 'Default', palette: {});

  SeasonTheme get defaultTheme => themeById('default') ?? themes.firstOrNull ?? _fallbackTheme;

  SeasonTheme? themeById(String id) {
    for (final t in themes) {
      if (t.id == id) return t;
    }
    return null;
  }

  SeasonDefinition? seasonById(String id) {
    for (final s in seasons) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// The theme of a season, or the default one when it is missing/disabled.
  SeasonTheme themeFor(SeasonDefinition season) {
    final t = themeById(season.themeId);
    return t != null && t.enabled ? t : defaultTheme;
  }

  SeasonResolver resolver([SeasonSettings? override]) => SeasonResolver(seasons: seasons, settings: override ?? settings);

  SeasonCatalog copyWith({
    List<SeasonDefinition>? seasons,
    List<SeasonTheme>? themes,
    Map<String, SeasonContent>? content,
    SeasonSettings? settings,
  }) => SeasonCatalog(
    seasons: seasons ?? this.seasons,
    themes: themes ?? this.themes,
    content: content ?? this.content,
    settings: settings ?? this.settings,
  );
}

/// Source of seasonal data. The mock implementation reads bundled JSON and
/// keeps admin edits on the device; a backend implementation will replace it
/// without changes to the engine or the UI.
abstract interface class SeasonRepository {
  Future<Result<SeasonCatalog>> load();

  /// All writes need `Permission.manageSeasons` (re-checked here, and again
  /// by the server once it exists).
  Future<Result<void>> saveSettings(AppUser actor, SeasonSettings settings);

  Future<Result<void>> saveSeason(AppUser actor, SeasonDefinition season);

  /// Custom seasons only.
  Future<Result<void>> deleteSeason(AppUser actor, String id);

  Future<Result<void>> saveTheme(AppUser actor, SeasonTheme theme);

  /// Custom themes only; refused while a season still uses it.
  Future<Result<void>> deleteTheme(AppUser actor, String id);

  Future<Result<void>> saveContent(AppUser actor, SeasonContent content);

  /// Removes every admin edit (back to the shipped data).
  Future<Result<void>> resetAll(AppUser actor);
}
