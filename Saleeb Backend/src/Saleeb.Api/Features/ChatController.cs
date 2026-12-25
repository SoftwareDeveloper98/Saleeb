using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Saleeb.Application.Features;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Chat;
using Saleeb.Application.Modules.Community;

namespace Saleeb.Api.Features;

/// <summary>Private chats and supervised groups. Child-safety rules are enforced here, not in the app.</summary>
[ApiController, Route("api/v1/chat"), Authorize, Produces("application/json")]
public sealed class ChatController : ControllerBase
{
    private readonly IMessenger _m;

    public ChatController(IMessenger m) => _m = m;

    [HttpGet("conversations"), ProducesResponseType(typeof(List<ConversationDto>), 200)]
    public async Task<List<ConversationDto>> Conversations(CancellationToken ct) => await _m.Send(new ChatConversationsRequest(), ct);

    /// <summary>Opens a conversation (marks it read for me).</summary>
    [HttpGet("conversations/{id:guid}"), ProducesResponseType(typeof(ChatRoomDto), 200)]
    public async Task<ChatRoomDto> Room(Guid id, CancellationToken ct) => await _m.Send(new ChatRoomRequest(id), ct);

    [HttpPost("conversations/{id:guid}/messages"), ProducesResponseType(typeof(IdDto), 201)]
    public async Task<IActionResult> Send(Guid id, SendMessageRequest r, CancellationToken ct) => (await _m.Send(new ChatSendRequest(id, r), ct)).ToActionResult();

    /// <summary>Reports a message to the moderation queue for a family the caller may access.</summary>
    [HttpPost("families/{familyId:guid}/messages/{id:guid}/report")]
    public async Task<IActionResult> ReportMessage(Guid familyId, Guid id, ReportWrite r, CancellationToken ct) =>
        (await _m.Send(new ModerationReportRequest(familyId, "chat_message", id, r.Reason, null, ct, r.ReasonEn), ct)).ToActionResult();

    /// <summary>Sets my reaction on a message; null/empty emoji or the same emoji again removes it.</summary>
    [HttpPut("messages/{id:guid}/reaction")]
    public async Task<IActionResult> React(Guid id, ReactRequest r, CancellationToken ct) => (await _m.Send(new ChatReactRequest(id, r), ct)).ToActionResult();

    [HttpGet("contacts"), ProducesResponseType(typeof(List<PersonDto>), 200)]
    public async Task<List<PersonDto>> Contacts(CancellationToken ct) => await _m.Send(new ChatContactsRequest(), ct);

    [HttpPost("conversations/private"), ProducesResponseType(typeof(IdDto), 200)]
    public async Task<IdDto> StartPrivate(StartPrivateRequest r, CancellationToken ct) => await _m.Send(new ChatStartPrivateRequest(r.OtherId), ct);

    [HttpPost("conversations/group"), ProducesResponseType(typeof(IdDto), 200)]
    public async Task<IdDto> CreateGroup(CreateGroupRequest r, CancellationToken ct) => await _m.Send(new ChatCreateGroupRequest(r), ct);

    [HttpGet("search"), ProducesResponseType(typeof(List<ChatMessageDto>), 200)]
    public async Task<List<ChatMessageDto>> Search([FromQuery] string? q, CancellationToken ct) => await _m.Send(new ChatSearchRequest(q), ct);
}
