import 'package:equatable/equatable.dart';
import 'package:saleeb_app/core/result/result.dart';

class CommunityPost extends Equatable {
  const CommunityPost({
    required this.id,
    required this.authorName,
    required this.text,
    required this.createdAt,
    required this.hearts,
    required this.claps,
    this.authorAvatar,
  });

  final String id;
  final String authorName;
  final String? authorAvatar;
  final String text;
  final DateTime createdAt;
  final int hearts;
  final int claps;

  @override
  List<Object?> get props => [
    id,
    authorName,
    authorAvatar,
    text,
    createdAt,
    hearts,
    claps,
  ];
}

class CommunityFeed extends Equatable {
  const CommunityFeed({required this.posts, required this.ifeehs});

  final List<CommunityPost> posts;

  /// Pre-approved quick phrases ("إفيهات") the student can post.
  final List<String> ifeehs;

  @override
  List<Object?> get props => [posts, ifeehs];
}

enum Reaction { heart, clap }

abstract interface class CommunityRepository {
  Future<Result<CommunityFeed>> getFeed();

  Future<Result<void>> post({required String authorId, required String text});

  Future<Result<void>> react({
    required String postId,
    required Reaction reaction,
  });
}

class GetCommunityFeed {
  const GetCommunityFeed(this._repo);

  final CommunityRepository _repo;

  Future<Result<CommunityFeed>> call() => _repo.getFeed();
}

class PostIfeeh {
  const PostIfeeh(this._repo);

  final CommunityRepository _repo;

  Future<Result<void>> call({required String authorId, required String text}) =>
      _repo.post(authorId: authorId, text: text);
}

class ReactToPost {
  const ReactToPost(this._repo);

  final CommunityRepository _repo;

  Future<Result<void>> call({
    required String postId,
    required Reaction reaction,
  }) => _repo.react(postId: postId, reaction: reaction);
}
