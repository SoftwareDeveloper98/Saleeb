import 'package:equatable/equatable.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/people/person_info.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/community/domain/feed_domain.dart';
import 'package:saleeb_app/features/my_account/domain/my_account_core.dart' show FriendRelation, Talent;

/// Relation between the viewer and the profile owner.
enum FriendStatus {
  self,
  none,

  /// The viewer sent a request that is still pending.
  requestSent,

  /// The profile owner sent the viewer a request.
  requestReceived,
  friends,
}

/// An Instagram-style public profile as the viewer is allowed to see it.
class SocialProfile extends Equatable {
  const SocialProfile({
    required this.person,
    required this.bio,
    required this.status,
    required this.friendCount,
    required this.postCount,
    required this.canViewMedia,
    required this.photos,
    required this.videos,
    required this.posts,
    required this.canChat,
    this.mutualCount = 0,
    this.relation = FriendRelation.notFriends,
    this.pendingAvatar,
    this.talents = const [],
    this.bioEn = '',
  });

  /// Number of friends the viewer and the owner have in common.
  final int mutualCount;

  /// Finer than [status]: also tells a rejected or cancelled request.
  final FriendRelation relation;
  final String? pendingAvatar;
  final List<Talent> talents;

  final PersonInfo person;
  final String bio;

  /// Additive English copy of [bio].
  final String bioEn;
  String get displayBio => localizedText(bio, bioEn);
  final FriendStatus status;
  final int friendCount;
  final int postCount;

  /// Students' photos/videos are only for themselves, their friends and staff
  /// in scope (child safety). Staff profiles are open.
  final bool canViewMedia;
  final List<String> photos;
  final List<String> videos;
  final List<FeedPost> posts;
  final bool canChat;

  @override
  List<Object?> get props => [person, bio, status, friendCount, postCount, canViewMedia, photos, videos, posts, mutualCount, relation, pendingAvatar, talents];
}

class FriendRequest extends Equatable {
  const FriendRequest({required this.from, required this.minutesAgo});

  final PersonInfo from;
  final int minutesAgo;

  @override
  List<Object?> get props => [from.id];
}

class FriendsOverview extends Equatable {
  const FriendsOverview({required this.friends, required this.incoming, required this.sent});

  final List<PersonInfo> friends;
  final List<FriendRequest> incoming;
  final List<PersonInfo> sent;

  @override
  List<Object?> get props => [friends, incoming, sent];
}

class AvatarReviewItem {
  const AvatarReviewItem({required this.studentId, required this.studentName, this.currentAvatar, required this.pendingAvatar});
  final String studentId;
  final String studentName;
  final String? currentAvatar;
  final String pendingAvatar;
}

abstract interface class SocialRepository {
  /// Students may select their own bio statements and hobbies; no approval is required.
  Future<Result<void>> updateStudentProfile(AppUser viewer, {required List<String> phraseIds, required List<String> talents, required bool isArabic});
  Future<Result<void>> requestAvatar(AppUser viewer, String avatar);
  Future<Result<List<AvatarReviewItem>>> pendingAvatars(AppUser viewer);
  Future<Result<void>> reviewAvatar(AppUser viewer, String studentId, {required bool approve});
  Future<Result<SocialProfile>> profile(AppUser viewer, String userId);

  /// Everyone the viewer is friends with / has pending requests with.
  Future<Result<FriendsOverview>> overview(AppUser viewer);

  Future<Result<void>> sendRequest(AppUser viewer, String userId);

  Future<Result<void>> cancelRequest(AppUser viewer, String userId);

  Future<Result<void>> accept(AppUser viewer, String userId);

  Future<Result<void>> decline(AppUser viewer, String userId);

  Future<Result<void>> unfriend(AppUser viewer, String userId);

  /// Active members the viewer may discover and befriend: same family only,
  /// excluding themself, matched by name.
  Future<Result<List<PersonInfo>>> searchFamilyMembers(AppUser viewer, String query);

  /// Friends in common with [userId]. Empty unless the viewer may see that profile.
  Future<Result<List<PersonInfo>>> mutualFriends(AppUser viewer, String userId);

  /// Own profile only: bio and/or profile picture.
  Future<Result<void>> updateProfile(AppUser viewer, {String? bio, String? avatar, String? bioEn});
}
