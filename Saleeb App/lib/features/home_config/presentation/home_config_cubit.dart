import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/home_config/domain/home_config.dart';
import 'package:saleeb_app/features/home_config/domain/home_config_repository.dart';

class HomeConfigState extends Equatable {
  const HomeConfigState({this.config = HomeConfig.empty, this.loaded = false, this.userId, this.familyId});

  final HomeConfig config;
  final bool loaded;

  /// Whose layout this is. A state never outlives the account it was loaded for.
  final String? userId;
  final String? familyId;

  @override
  List<Object?> get props => [config, loaded, userId, familyId];
}

/// Minimal layout used if the stored configuration cannot be read, so the
/// home page is never blank.
const homeFallbackConfig = HomeConfig([
  HomeSection(id: 'competitions', type: HomeSectionType.competitions, titleAr: 'المسابقات والإنجازات', titleEn: 'Competitions & Achievements', icon: 'trophy', settings: {'route': 'competition'}),
  HomeSection(id: 'season', type: HomeSectionType.seasonBanner),
  HomeSection(id: 'verse', type: HomeSectionType.verse),
  HomeSection(id: 'meeting', type: HomeSectionType.nextMeeting),
]);

/// What users see on the home page: the layout of the *signed-in user's own
/// family*. A singleton: publishing calls [load] so the live page updates
/// without a restart; sign-out calls [clear] so nothing leaks to the next account.
class HomeConfigCubit extends Cubit<HomeConfigState> {
  HomeConfigCubit(this._repo) : super(const HomeConfigState());

  final HomeConfigRepository _repo;
  AppUser? _user;
  String? _preview;

  Future<void> load(AppUser user, {String? previewFamilyId}) async {
    _user = user;
    _preview = previewFamilyId;
    // A different account must never see the previous one's layout.
    if (state.userId != user.id) emit(const HomeConfigState());
    final r = await _repo.published(user, familyId: previewFamilyId);
    if (isClosed) return;
    final c = r.valueOrNull;
    emit(HomeConfigState(config: c == null || c.sections.isEmpty ? homeFallbackConfig : c, loaded: true, userId: user.id, familyId: previewFamilyId ?? user.familyId));
  }

  /// Re-reads the published layout for the last user (picks up a publish or a
  /// scheduled go-live made on another device; equal layouts do not rebuild).
  Future<void> refresh() async {
    final u = _user;
    if (u != null) await load(u, previewFamilyId: _preview);
  }

  /// Drops the cached layout (sign-out / account switch).
  void clear() {
    _user = null;
    if (!isClosed) emit(const HomeConfigState());
  }
}
