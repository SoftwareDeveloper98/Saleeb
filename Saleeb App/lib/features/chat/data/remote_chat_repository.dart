import 'package:dio/dio.dart';
import 'package:saleeb_app/core/people/person_info.dart';
import 'package:saleeb_app/core/media/media_upload.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/chat/domain/chat_domain.dart';

/// Chat against `api/v1/chat/*`. The child-safety rules (no student-to-student
/// private chats, supervised groups, blocked text, family scope) are decided
/// by the server; this class only maps the answers.
class RemoteChatRepository implements ChatRepository {
  RemoteChatRepository(this._dio);

  final Dio _dio;

  Future<Result<T>> _run<T>(Future<T> Function() body) async {
    try {
      return Result.ok(await body());
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }

  static PersonInfo _person(Object? j) {
    final m = j as Map<String, dynamic>;
    return PersonInfo(
      id: '${m['id']}',
      name: '${m['name']}',
      displayName: '${m['name']}',
      role: UserRole.fromId(m['role'] as String?),
      avatar: m['avatar'] as String?,
    );
  }

  static ChatMessage _message(Map<String, dynamic> j) => ChatMessage(
        id: '${j['id']}',
        sender: _person(j['sender']),
        text: '${j['text'] ?? ''}',
        media: j['media'] as String?,
        createdAt: DateTime.parse('${j['createdAt']}').toLocal(),
        readBy: [for (final e in (j['readBy'] as List? ?? const [])) '$e'],
        reactions: {for (final e in (j['reactions'] as Map? ?? const {}).entries) '${e.key}': '${e.value}'},
        mine: j['mine'] == true,
        textEn: '${j['textEn'] ?? ''}',
      );

  static ChatConversation _conversation(Map<String, dynamic> j) {
    final at = j['lastAt'];
    return ChatConversation(
      id: '${j['id']}',
      isGroup: j['isGroup'] == true,
      title: '${j['title'] ?? ''}',
      members: [for (final p in (j['members'] as List? ?? const [])) _person(p)],
      lastMessage: j['lastMessage'] as String?,
      lastAt: at == null ? null : DateTime.parse('$at').toLocal(),
      unread: (j['unread'] as num?)?.toInt() ?? 0,
      other: j['other'] == null ? null : _person(j['other']),
      titleEn: '${j['titleEn'] ?? ''}',
    );
  }

  @override
  Future<Result<List<ChatConversation>>> conversations(AppUser viewer) => _run(() async {
        final r = await _dio.get<List<dynamic>>('chat/conversations');
        return [for (final c in r.data ?? const []) _conversation(c as Map<String, dynamic>)];
      });

  @override
  Future<Result<ChatRoom>> room(AppUser viewer, String conversationId) => _run(() async {
        final r = await _dio.get<Map<String, dynamic>>('chat/conversations/$conversationId');
        final d = r.data!;
        return ChatRoom(
          conversation: _conversation(d['conversation'] as Map<String, dynamic>),
          messages: [for (final m in (d['messages'] as List? ?? const [])) _message(m as Map<String, dynamic>)],
          otherBlockedByMe: d['otherBlockedByMe'] == true,
        );
      });

  @override
  Future<Result<void>> send(AppUser viewer, String conversationId, String text, {String? media, String? textEn}) => _run<void>(() async {
        final uploaded = media == null ? null : await resolveMediaUrl(_dio, media, familyId: viewer.familyId);
        final en = textEn?.trim() ?? '';
        await _dio.post<void>('chat/conversations/$conversationId/messages', data: {'text': text, 'media': uploaded, if (en.isNotEmpty) 'textEn': en});
      });

  @override
  Future<Result<void>> react(AppUser viewer, String messageId, String? emoji) => _run<void>(() async {
        await _dio.put<void>('chat/messages/$messageId/reaction', data: {'emoji': emoji});
      });

  @override
  Future<Result<void>> reportMessage(AppUser viewer, String familyId, String messageId, String reason) =>
      _run<void>(() async {
        await _dio.post<void>('chat/families/$familyId/messages/$messageId/report', data: {'reason': reason});
      });

  @override
  Future<Result<void>> blockUser(AppUser viewer, String userId) => _run<void>(() async {
        await _dio.put<void>('community/blocks/$userId');
      });

  @override
  Future<Result<void>> unblockUser(AppUser viewer, String userId) => _run<void>(() async {
        await _dio.delete<void>('community/blocks/$userId');
      });

  @override
  Future<Result<List<PersonInfo>>> contacts(AppUser viewer) => _run(() async {
        final r = await _dio.get<List<dynamic>>('chat/contacts');
        return [for (final p in r.data ?? const []) _person(p)];
      });

  @override
  Future<Result<String>> startPrivate(AppUser viewer, String otherId) => _run(() async {
        final r = await _dio.post<Map<String, dynamic>>('chat/conversations/private', data: {'otherId': otherId});
        return '${r.data!['id']}';
      });

  @override
  Future<Result<String>> createGroup(AppUser viewer, String title, List<String> memberIds, {String? titleEn}) => _run(() async {
        final en = titleEn?.trim() ?? '';
        final r = await _dio.post<Map<String, dynamic>>('chat/conversations/group', data: {'title': title, 'memberIds': memberIds, if (en.isNotEmpty) 'titleEn': en});
        return '${r.data!['id']}';
      });

  @override
  Future<Result<List<ChatMessage>>> search(AppUser viewer, String query) => _run(() async {
        final q = query.trim();
        if (q.isEmpty) return <ChatMessage>[];
        final r = await _dio.get<List<dynamic>>('chat/search', queryParameters: {'q': q});
        return [for (final m in r.data ?? const []) _message(m as Map<String, dynamic>)];
      });
}
