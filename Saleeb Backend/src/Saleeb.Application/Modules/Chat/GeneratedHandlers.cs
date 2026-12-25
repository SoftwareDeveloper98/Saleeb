using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Features;
using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Modules.Chat;

namespace Saleeb.Application.Modules.Chat;

public sealed record ChatConversationsRequest : IRequest<List<ConversationDto>>;
public sealed class ChatConversationsHandler(ChatOperations ops) : IRequestHandler<ChatConversationsRequest, List<ConversationDto>>
{
    public Task<List<ConversationDto>> Handle(ChatConversationsRequest request, CancellationToken ct) => ops.Conversations(ct);
}

public sealed record ChatRoomRequest(Guid conversationId) : IRequest<ChatRoomDto>;
public sealed class ChatRoomHandler(ChatOperations ops) : IRequestHandler<ChatRoomRequest, ChatRoomDto>
{
    public Task<ChatRoomDto> Handle(ChatRoomRequest request, CancellationToken ct) => ops.Room(request.conversationId, ct);
}

public sealed record ChatSendRequest(Guid conversationId, SendMessageRequest r) : IRequest<ApiResult>;
public sealed class ChatSendHandler(ChatOperations ops) : IRequestHandler<ChatSendRequest, ApiResult>
{
    public Task<ApiResult> Handle(ChatSendRequest request, CancellationToken ct) => ops.Send(request.conversationId, request.r, ct);
}

public sealed record ChatReactRequest(Guid messageId, ReactRequest r) : IRequest<ApiResult>;
public sealed class ChatReactHandler(ChatOperations ops) : IRequestHandler<ChatReactRequest, ApiResult>
{
    public Task<ApiResult> Handle(ChatReactRequest request, CancellationToken ct) => ops.React(request.messageId, request.r, ct);
}

public sealed record ChatContactsRequest : IRequest<List<PersonDto>>;
public sealed class ChatContactsHandler(ChatOperations ops) : IRequestHandler<ChatContactsRequest, List<PersonDto>>
{
    public Task<List<PersonDto>> Handle(ChatContactsRequest request, CancellationToken ct) => ops.Contacts(ct);
}

public sealed record ChatStartPrivateRequest(Guid otherId) : IRequest<IdDto>;
public sealed class ChatStartPrivateHandler(ChatOperations ops) : IRequestHandler<ChatStartPrivateRequest, IdDto>
{
    public Task<IdDto> Handle(ChatStartPrivateRequest request, CancellationToken ct) => ops.StartPrivate(request.otherId, ct);
}

public sealed record ChatCreateGroupRequest(CreateGroupRequest r) : IRequest<IdDto>;
public sealed class ChatCreateGroupHandler(ChatOperations ops) : IRequestHandler<ChatCreateGroupRequest, IdDto>
{
    public Task<IdDto> Handle(ChatCreateGroupRequest request, CancellationToken ct) => ops.CreateGroup(request.r, ct);
}

public sealed record ChatSearchRequest(string? q) : IRequest<List<ChatMessageDto>>;
public sealed class ChatSearchHandler(ChatOperations ops) : IRequestHandler<ChatSearchRequest, List<ChatMessageDto>>
{
    public Task<List<ChatMessageDto>> Handle(ChatSearchRequest request, CancellationToken ct) => ops.Search(request.q, ct);
}
