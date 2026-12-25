import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/storage/local_storage.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/seasons/domain/coptic_calendar.dart';
import 'package:saleeb_app/features/seasons/domain/season_content.dart';
import 'package:saleeb_app/features/seasons/domain/season_models.dart';
import 'package:saleeb_app/features/seasons/domain/season_repository.dart';
import 'package:saleeb_app/features/seasons/domain/season_resolver.dart';
import 'package:saleeb_app/features/seasons/domain/season_theme.dart';
import 'package:saleeb_app/features/seasons/presentation/season_palette_builder.dart';

class SeasonState {
  const SeasonState({
    this.loaded = false,
    this.catalog = SeasonCatalog.empty,
    required this.today,
    this.active,
    this.previewSeasonId,
    this.previewTheme,
    this.simulatedDate,
    this.userEffects = true,
    this.revision = 0,
  });

  final bool loaded;
  final SeasonCatalog catalog;

  /// The date the engine is evaluating (real today, or the simulated date).
  final DateTime today;
  final ActiveSeason? active;

  /// Admin preview: shows another season's look without publishing it.
  final String? previewSeasonId;

  /// Admin preview of an unsaved theme draft (the editor's "Preview").
  final SeasonTheme? previewTheme;

  /// Admin testing mode: pretend today is this date (this session only).
  final DateTime? simulatedDate;

  /// The person's own "reduce effects" choice.
  final bool userEffects;

  /// Bumped whenever the *look* (palette / typography) actually changes; the
  /// app rebuilds its tree only then.
  final int revision;

  bool get isPreviewing => previewSeasonId != null || previewTheme != null;

  bool get isSimulating => simulatedDate != null;

  /// The season whose look and words are on screen right now.
  SeasonDefinition? get season {
    final p = previewSeasonId == null ? null : catalog.seasonById(previewSeasonId!);
    return p ?? active?.season;
  }

  SeasonTheme get theme {
    if (previewTheme != null) return previewTheme!;
    final s = season;
    return s == null ? catalog.defaultTheme : catalog.themeFor(s);
  }

  /// Content of the season, or a generic greeting for a feast without one.
  SeasonContent? get content {
    final s = season;
    return s == null ? null : catalog.content[s.id];
  }

  bool get effectsOn => catalog.settings.effectsEnabled && userEffects;

  SeasonState copyWith({
    bool? loaded,
    SeasonCatalog? catalog,
    DateTime? today,
    ActiveSeason? active,
    String? previewSeasonId,
    SeasonTheme? previewTheme,
    bool clearPreview = false,
    DateTime? simulatedDate,
    bool clearSimulated = false,
    bool? userEffects,
    int? revision,
  }) => SeasonState(
    loaded: loaded ?? this.loaded,
    catalog: catalog ?? this.catalog,
    today: today ?? this.today,
    active: active ?? this.active,
    previewSeasonId: previewSeasonId ?? (clearPreview ? null : this.previewSeasonId),
    previewTheme: previewTheme ?? (clearPreview ? null : this.previewTheme),
    simulatedDate: clearSimulated ? null : (simulatedDate ?? this.simulatedDate),
    userEffects: userEffects ?? this.userEffects,
    revision: revision ?? this.revision,
  );
}

/// The season engine's controller: loads the catalog, picks the active season
/// (override → schedule → Church calendar → regular), applies its palette to
/// the whole app and re-evaluates at local midnight and on app resume.
///
/// There is exactly one timer (to the next local midnight); no polling.
class SeasonCubit extends Cubit<SeasonState> {
  SeasonCubit(this._repo, this._storage, {DateTime Function()? now})
    : _now = now ?? DateTime.now,
      super(SeasonState(today: dateOnly((now ?? DateTime.now)()), userEffects: _storage.readJson(_effectsKey) != false));

  static const _effectsKey = 'season_user_effects';

  final SeasonRepository _repo;
  final LocalStorage _storage;
  final DateTime Function() _now;
  Timer? _midnight;

  DateTime get _realToday => dateOnly(_now());

  /// Safe default: the regular look until the catalog loads (or if it fails).
  Future<void> load() async {
    final result = await _repo.load();
    if (isClosed) return;
    switch (result) {
      case Ok<SeasonCatalog>(:final value):
        _publish(value, loaded: true);
      case Err<SeasonCatalog>():
        // Calendar data could not be loaded: keep the regular theme.
        _apply(state.copyWith(loaded: true, catalog: SeasonCatalog.empty));
    }
    _scheduleMidnight();
  }

  void _publish(SeasonCatalog catalog, {bool loaded = true}) {
    final today = state.simulatedDate ?? _realToday;
    final active = catalog.resolver().resolve(today);
    _apply(state.copyWith(loaded: loaded, catalog: catalog, today: today, active: active));
  }

  /// Applies the palette/typography globally and emits. [revision] changes
  /// only when the look changed, so unchanged states never rebuild the app.
  void _apply(SeasonState next) {
    final theme = next.theme;
    final palette = paletteOf(theme);
    final prev = state.theme;
    final changed = palette != AppColors.basePalette ||
        theme.headingWeight != AppText.headingWeight ||
        theme.fontScale != AppText.fontScale ||
        theme.shape != prev.shape ||
        theme.bannerImage != prev.bannerImage ||
        theme.effects != prev.effects ||
        theme.decorations != prev.decorations ||
        theme.platformAssets['webIcon'] != prev.platformAssets['webIcon'];
    AppColors.applyPalette(palette, dark: AppColors.isDark);
    AppText.configure(headingWeight: theme.headingWeight, fontScale: theme.fontScale);
    emit(next.copyWith(revision: changed ? state.revision + 1 : state.revision));
  }

  /// Re-evaluates the date (midnight, resume from background, timezone change).
  void refresh() {
    if (!state.loaded) return;
    final today = state.simulatedDate ?? _realToday;
    final active = state.catalog.resolver().resolve(today);
    final sameSeason = active.season.id == state.active?.season.id && active.source == state.active?.source;
    if (sameSeason && today == state.today) {
      _scheduleMidnight();
      return;
    }
    _apply(state.copyWith(today: today, active: active));
    _scheduleMidnight();
  }

  void _scheduleMidnight() {
    _midnight?.cancel();
    final n = _now();
    final next = DateTime(n.year, n.month, n.day + 1);
    // +2 s so the new local day has certainly started.
    _midnight = Timer(next.difference(n) + const Duration(seconds: 2), refresh);
  }

  // ---- admin preview & testing (never published) ----

  void preview(String seasonId) => _apply(state.copyWith(clearPreview: true, previewSeasonId: seasonId));

  void previewThemeDraft(SeasonTheme theme) => _apply(state.copyWith(clearPreview: true, previewTheme: theme));

  void stopPreview() => _apply(state.copyWith(clearPreview: true));

  void simulate(DateTime? date) {
    if (date == null) {
      _apply(state.copyWith(clearSimulated: true));
      refresh();
      return;
    }
    final d = dateOnly(date);
    final active = state.catalog.resolver().resolve(d);
    _apply(state.copyWith(simulatedDate: d, today: d, active: active));
  }

  /// What a date would resolve to with the *current* settings (no state change).
  ActiveSeason resolveFor(DateTime date) => state.catalog.resolver().resolve(date);

  // ---- the person's own preference ----

  Future<void> setUserEffects(bool on) async {
    await _storage.writeJson(_effectsKey, on);
    emit(state.copyWith(userEffects: on));
  }

  // ---- admin writes (each re-checks Permission.manageSeasons in the repo) ----

  Future<Failure?> _write(Future<Result<void>> Function() action) async {
    final r = await action();
    if (r case Err<void>(:final failure)) return failure;
    final fresh = await _repo.load();
    if (isClosed) return null;
    if (fresh case Ok<SeasonCatalog>(:final value)) _publish(value);
    return null;
  }

  Future<Failure?> saveSettings(AppUser actor, SeasonSettings s) => _write(() => _repo.saveSettings(actor, s));

  Future<Failure?> setAuto(AppUser actor, bool on) =>
      saveSettings(actor, state.catalog.settings.copyWith(autoEnabled: on));

  /// Publishes a manual override (wins over the calendar until [until] or
  /// until removed).
  Future<Failure?> setOverride(AppUser actor, String seasonId, {DateTime? until}) =>
      saveSettings(actor, state.catalog.settings.copyWith(override: SeasonOverride(seasonId: seasonId, until: until)));

  Future<Failure?> clearOverride(AppUser actor) =>
      saveSettings(actor, state.catalog.settings.copyWith(clearOverride: true));

  Future<Failure?> saveSeason(AppUser actor, SeasonDefinition s) => _write(() => _repo.saveSeason(actor, s));

  Future<Failure?> deleteSeason(AppUser actor, String id) => _write(() => _repo.deleteSeason(actor, id));

  Future<Failure?> saveTheme(AppUser actor, SeasonTheme t) => _write(() => _repo.saveTheme(actor, t));

  Future<Failure?> deleteTheme(AppUser actor, String id) => _write(() => _repo.deleteTheme(actor, id));

  Future<Failure?> saveContent(AppUser actor, SeasonContent c) => _write(() => _repo.saveContent(actor, c));

  Future<Failure?> resetAll(AppUser actor) => _write(() => _repo.resetAll(actor));

  @override
  Future<void> close() {
    _midnight?.cancel();
    return super.close();
  }
}
