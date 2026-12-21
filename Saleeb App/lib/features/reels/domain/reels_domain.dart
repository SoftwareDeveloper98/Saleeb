import 'package:saleeb_app/core/performance/paging.dart';
import 'package:equatable/equatable.dart';
import 'package:saleeb_app/core/media/media_ref.dart';
import 'package:saleeb_app/core/people/person_info.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

class Reel extends Equatable {
  const Reel({
    required this.id,
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.videoUrl,
    required this.durationSeconds,
    required this.likes,
    required this.liked,
    required this.saved,
    required this.shares,
    this.author,
    this.thumbnail,
    this.reactions = const {},
    this.myReaction,
    this.commentCount = 0,
    this.familyId,
  });

  /// Reaction id -> count (seed likes are counted as `like`).
  final Map<String, int> reactions;
  final String? myReaction;
  final int commentCount;

  /// The family of the author; content is only shown inside that family.
  final String? familyId;

  final String id;
  final String badge;
  final String title;
  final String subtitle;
  final String videoUrl;
  final int durationSeconds;
  final int likes;
  final bool liked;
  final bool saved;
  final int shares;
  final PersonInfo? author;
  final String? thumbnail;

  /// A reel is either a video or a single photo.
  bool get isVideo => MediaRef.isVideo(videoUrl);

  @override
  List<Object?> get props => [id, likes, liked, saved, shares, title, myReaction, commentCount, reactions.length];
}

/// Progress of a mock upload: 0..1, then `done`.
class UploadProgress extends Equatable {
  const UploadProgress(this.fraction, {this.done = false, this.reelId});

  final double fraction;
  final bool done;
  final String? reelId;

  @override
  List<Object?> get props => [fraction, done, reelId];
}

abstract interface class ReelsRepository {
  Future<Result<List<Reel>>> feed(AppUser viewer);

  /// One page of the reels feed. Production contract:
  /// `GET /reels?limit=10&cursor=<opaque>`. The mock slices [feed].
  Future<Result<PageResult<Reel>>> feedPage(AppUser viewer, PageRequest request);

  Future<Result<void>> toggleLike(AppUser viewer, String reelId);

  /// Sets, changes or removes (`null`) the viewer's reaction on a reel.
  Future<Result<void>> react(AppUser viewer, String reelId, String? reaction);

  Future<Result<void>> toggleSave(AppUser viewer, String reelId);

  Future<Result<void>> registerShare(AppUser viewer, String reelId);

  /// Streams upload progress. [media] is a picked photo or video reference
  /// (see `MediaRef`); the mock stores the reference on the device, the real
  /// implementation will stream a multipart request.
  Stream<UploadProgress> upload(
    AppUser viewer, {
    required String title,
    required String description,
    required String media,
    int? durationSeconds,
    String? thumbnailUrl,
  });
}
