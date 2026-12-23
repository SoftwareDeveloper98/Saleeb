import 'package:equatable/equatable.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/people/person_info.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

class ChatMessage extends Equatable {
  const ChatMessage({
    required this.id,
    required this.sender,
    required this.text,
    required this.media,
    required this.createdAt,
    required this.readBy,
    required this.reactions,
    required this.mine,
    this.textEn = '',
  });

  final String id;
  final PersonInfo sender;
  final String text;

  /// Additive English copy; falls back to [text] when empty.
  final String textEn;

  String get displayText => localizedText(text, textEn);
  final String? media;
  final DateTime createdAt;
  final List<String> readBy;
  final Map<String, String> reactions;
  final bool mine;

  /// Read by somebody other than the sender.
  bool get seen => readBy.any((id) => id != sender.id);

  @override
  List<Object?> get props => [id, text, readBy, reactions];
}

class ChatConversation extends Equatable {
  const ChatConversation({
    required this.id,
    required this.isGroup,
    required this.title,
    required this.members,
    required this.lastMessage,
    required this.lastAt,
    required this.unread,
    this.other,
    this.titleEn = '',
  });

  final String id;
  final bool isGroup;
  final String title;

  /// Additive English copy; falls back to [title] when empty.
  final String titleEn;

  String get displayTitle => localizedText(title, titleEn);
  final List<PersonInfo> members;
  final String? lastMessage;
  final DateTime? lastAt;
  final int unread;

  /// The other person of a private chat.
  final PersonInfo? other;

  @override
  List<Object?> get props => [id, lastMessage, lastAt, unread, title];
}

class ChatRoom extends Equatable {
  const ChatRoom({required this.conversation, required this.messages, this.otherBlockedByMe = false});

  final ChatConversation conversation;
  final List<ChatMessage> messages;
  final bool otherBlockedByMe;

  @override
  List<Object?> get props => [conversation, messages, otherBlockedByMe];
}

abstract interface class ChatRepository {
  Future<Result<List<ChatConversation>>> conversations(AppUser viewer);

  Future<Result<ChatRoom>> room(AppUser viewer, String conversationId);

  Future<Result<void>> send(
    AppUser viewer,
    String conversationId,
    String text, {
    String? media,
    String? textEn,
  });

  Future<Result<void>> react(AppUser viewer, String messageId, String? emoji);

  Future<Result<void>> reportMessage(AppUser viewer, String familyId, String messageId, String reason);

  Future<Result<void>> blockUser(AppUser viewer, String userId);

  Future<Result<void>> unblockUser(AppUser viewer, String userId);

  /// People this user may start a private chat with (child-safety filtered).
  Future<Result<List<PersonInfo>>> contacts(AppUser viewer);

  Future<Result<String>> startPrivate(AppUser viewer, String otherId);

  Future<Result<String>> createGroup(
    AppUser viewer,
    String title,
    List<String> memberIds, {
    String? titleEn,
  });

  Future<Result<List<ChatMessage>>> search(AppUser viewer, String query);
}
