import 'package:saleeb_app/core/async/async_state.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/people/person_info.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/chat/domain/chat_domain.dart';

class ConversationsCubit extends AsyncCubit<List<ChatConversation>> {
  ConversationsCubit({required this.viewer, required this.repo});

  final AppUser viewer;
  final ChatRepository repo;

  @override
  Future<Result<List<ChatConversation>>> fetch() => repo.conversations(viewer);
}

class ChatRoomCubit extends AsyncCubit<ChatRoom> {
  ChatRoomCubit({required this.viewer, required this.repo, required this.conversationId});

  final AppUser viewer;
  final ChatRepository repo;
  final String conversationId;

  @override
  Future<Result<ChatRoom>> fetch() => repo.room(viewer, conversationId);

  Future<Failure?> send(String text, {String? media, String? textEn}) =>
      mutate(() => repo.send(viewer, conversationId, text, media: media, textEn: textEn));

  Future<Failure?> react(String messageId, String? emoji) =>
      mutate(() => repo.react(viewer, messageId, emoji));

  Future<Failure?> reportMessage(String familyId, String messageId, String reason) =>
      mutate(() => repo.reportMessage(viewer, familyId, messageId, reason));

  Future<Failure?> blockUser(String userId) =>
      mutate(() => repo.blockUser(viewer, userId));

  Future<Failure?> unblockUser(String userId) =>
      mutate(() => repo.unblockUser(viewer, userId));
}

class ContactsCubit extends AsyncCubit<List<PersonInfo>> {
  ContactsCubit({required this.viewer, required this.repo});

  final AppUser viewer;
  final ChatRepository repo;

  @override
  Future<Result<List<PersonInfo>>> fetch() => repo.contacts(viewer);

  Future<Result<String>> startPrivate(String otherId) => repo.startPrivate(viewer, otherId);

  Future<Result<String>> createGroup(String title, List<String> ids, {String? titleEn}) =>
      repo.createGroup(viewer, title, ids, titleEn: titleEn);
}
