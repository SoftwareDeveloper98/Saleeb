using System.ComponentModel.DataAnnotations;

namespace Saleeb.Application.Features;

public sealed record ChatMessageDto(Guid Id, PersonDto Sender, string Text, string? Media, DateTime CreatedAt, List<Guid> ReadBy, Dictionary<Guid, string> Reactions, bool Mine, string? TextEn = null);
public sealed record ConversationDto(Guid Id, bool IsGroup, string Title, List<PersonDto> Members, string? LastMessage, DateTime? LastAt, int Unread, PersonDto? Other, string? TitleEn = null);
public sealed record ChatRoomDto(ConversationDto Conversation, List<ChatMessageDto> Messages, bool OtherBlockedByMe = false);
public sealed record IdDto(Guid Id);

public sealed record SendMessageRequest([MaxLength(2000)] string? Text, [MaxLength(500)] string? Media, [MaxLength(2000)] string? TextEn = null);
public sealed record ReactRequest([MaxLength(16)] string? Emoji);
public sealed record StartPrivateRequest([Required] Guid OtherId);
public sealed record CreateGroupRequest([Required, MaxLength(200)] string Title, [Required] List<Guid> MemberIds, [MaxLength(200)] string? TitleEn = null);
