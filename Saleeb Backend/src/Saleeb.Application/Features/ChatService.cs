using Microsoft.EntityFrameworkCore;

namespace Saleeb.Application.Features;

public interface IChatService
{
    Task<List<ConversationDto>> Conversations(CancellationToken ct);
    Task<ChatRoomDto> Room(Guid conversationId, CancellationToken ct);
    Task<ApiResult> Send(Guid conversationId, SendMessageRequest r, CancellationToken ct);
    Task<ApiResult> React(Guid messageId, ReactRequest r, CancellationToken ct);
    Task<List<PersonDto>> Contacts(CancellationToken ct);
    Task<IdDto> StartPrivate(Guid otherId, CancellationToken ct);
    Task<IdDto> CreateGroup(CreateGroupRequest r, CancellationToken ct);
    Task<List<ChatMessageDto>> Search(string? q, CancellationToken ct);
}

/// <summary>
/// Chat with the child-safety rules enforced on the SERVER (the app only renders):
/// students never chat privately with students; a private chat between staff and a student needs a shared family;
/// groups need 3+ members, are created by staff only, and a group with students always has a staff member.
/// </summary>
public sealed class ChatService : ServiceBase, IChatService
{
    private static readonly string[] Blocked = { "شتيمة", "badword", "spam-link" };
    private readonly IAppDbContext _db;
    private readonly IAccessService _a;
    private readonly IClock _clock;

    public ChatService(IAppDbContext db, IAccessService a, IClock c) { _db = db; _a = a; _clock = c; }

    private static PersonDto P(User u) => new(u.Id, u.DisplayName ?? u.FullName, u.Avatar, u.Role);

    private async Task<Conversation> MyConversation(Guid id, CancellationToken ct)
    {
        var me = _a.UserId;
        var c = await _db.Conversations.FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw ApiException.NotFound("Conversation");
        // A non-member gets 404, never 403: the conversation's existence is not leaked.
        if (!await _db.ConversationMembers.AnyAsync(m => m.ConversationId == id && m.UserId == me, ct)) throw ApiException.NotFound("Conversation");
        return c;
    }

    private async Task<bool> ShareFamily(Guid a, Guid b, CancellationToken ct) =>
        await _db.FamilyMembers.AnyAsync(x => x.UserId == a && _db.FamilyMembers.Any(y => y.UserId == b && y.FamilyId == x.FamilyId), ct);

    private Task<bool> IsBlocked(Guid first, Guid second, CancellationToken ct) =>
        _db.UserBlocks.AnyAsync(b =>
            (b.BlockerId == first && b.BlockedId == second) ||
            (b.BlockerId == second && b.BlockedId == first), ct);

    private async Task<bool> CanChat(User from, User to, CancellationToken ct)
    {
        if (from.Id == to.Id || await IsBlocked(from.Id, to.Id, ct)) return false;
        if (from.Role == Roles.Student && to.Role == Roles.Student) return false;
        if (from.Role == Roles.Admin || to.Role == Roles.Admin) return true;
        return await ShareFamily(from.Id, to.Id, ct);
    }

    // ------------------------------------------------------------------ reading
    private async Task<List<ConversationDto>> Build(IReadOnlyCollection<Guid> convIds, CancellationToken ct)
    {
        var me = _a.UserId;
        var convs = await _db.Conversations.Where(c => convIds.Contains(c.Id)).ToListAsync(ct);
        var members = await _db.ConversationMembers.Where(m => convIds.Contains(m.ConversationId)).Select(m => new { m.ConversationId, m.UserId, m.LastReadAt }).ToListAsync(ct);
        var userIds = members.Select(m => m.UserId).Distinct().ToList();
        var users = await _db.Users.Where(u => userIds.Contains(u.Id)).ToDictionaryAsync(u => u.Id, ct);
        var last = await _db.ChatMessages.Where(m => convIds.Contains(m.ConversationId)).GroupBy(m => m.ConversationId)
            .Select(g => g.OrderByDescending(m => m.CreatedAt).Select(m => new { m.ConversationId, m.Text, m.CreatedAt }).First()).ToListAsync(ct);
        // Count unread rows in the database instead of materializing every message
        // timestamp and counting on the API process (large histories can be millions).
        var unread = await (
            from message in _db.ChatMessages
            join member in _db.ConversationMembers.Where(m => m.UserId == me)
                on message.ConversationId equals member.ConversationId
            where convIds.Contains(message.ConversationId) && message.SenderId != me &&
                message.CreatedAt > member.LastReadAt
            group message by message.ConversationId into messages
            select new { ConversationId = messages.Key, Count = messages.Count() }
        ).ToDictionaryAsync(x => x.ConversationId, x => x.Count, ct);
        return convs.Select(c =>
        {
            var ms = members.Where(m => m.ConversationId == c.Id).Select(m => users.GetValueOrDefault(m.UserId)).Where(u => u != null).Select(u => P(u!)).ToList();
            var l = last.FirstOrDefault(x => x.ConversationId == c.Id);
            var isGroup = c.Type == "group";
            var other = isGroup ? null : ms.FirstOrDefault(p => p.Id != me);
            return new ConversationDto(c.Id, isGroup, isGroup ? c.Title ?? "" : other?.Name ?? "", ms, l == null ? null : (l.Text.Length == 0 ? "📷" : l.Text), l?.CreatedAt,
                unread.GetValueOrDefault(c.Id), other, isGroup ? c.TitleEn : null);
        }).OrderByDescending(c => c.LastAt ?? DateTime.MinValue).ToList();
    }

    public async Task<List<ConversationDto>> Conversations(CancellationToken ct)
    {
        var me = _a.UserId;
        var ids = await _db.ConversationMembers.Where(m => m.UserId == me).Select(m => m.ConversationId).ToListAsync(ct);
        return await Build(ids, ct);
    }

    private async Task<List<ChatMessageDto>> Messages(IQueryable<ChatMessage> q, CancellationToken ct)
    {
        var me = _a.UserId;
        var msgs = await q.ToListAsync(ct);
        var ids = msgs.Select(m => m.Id).ToList();
        var convIds = msgs.Select(m => m.ConversationId).Distinct().ToList();
        var senders = msgs.Select(m => m.SenderId).Distinct().ToList();
        var users = await _db.Users.Where(u => senders.Contains(u.Id)).ToDictionaryAsync(u => u.Id, ct);
        var reactions = await _db.ChatReactions.Where(r => ids.Contains(r.MessageId)).ToListAsync(ct);
        var reads = await _db.ConversationMembers.Where(m => convIds.Contains(m.ConversationId)).Select(m => new { m.ConversationId, m.UserId, m.LastReadAt }).ToListAsync(ct);
        return msgs.Select(m => new ChatMessageDto(m.Id, P(users[m.SenderId]), m.Text, m.MediaUrl, m.CreatedAt,
            reads.Where(r => r.ConversationId == m.ConversationId && (r.UserId == m.SenderId || r.LastReadAt >= m.CreatedAt)).Select(r => r.UserId).ToList(),
            reactions.Where(r => r.MessageId == m.Id).ToDictionary(r => r.UserId, r => r.Emoji), m.SenderId == me, m.TextEn)).ToList();
    }

    public async Task<ChatRoomDto> Room(Guid conversationId, CancellationToken ct)
    {
        var c = await MyConversation(conversationId, ct);
        var me = _a.UserId;
        var mem = await _db.ConversationMembers.FirstAsync(m => m.ConversationId == c.Id && m.UserId == me, ct);
        mem.LastReadAt = _clock.UtcNow; // opening the room marks everything read
        await _db.SaveChangesAsync(ct);
        var conv = (await Build(new[] { c.Id }, ct)).First();
        var otherBlockedByMe = false;
        if (c.Type == "private")
        {
            var otherId = await _db.ConversationMembers
                .Where(m => m.ConversationId == c.Id && m.UserId != me)
                .Select(m => m.UserId).FirstOrDefaultAsync(ct);
            otherBlockedByMe = otherId != Guid.Empty && await _db.UserBlocks.AnyAsync(
                b => b.BlockerId == me && b.BlockedId == otherId, ct);
        }
        // Return the newest window, but preserve chronological order for the client.
        // Taking the first 500 ascending silently hid every recent message in busy rooms.
        var msgs = await Messages(_db.ChatMessages.Where(m => m.ConversationId == c.Id)
            .OrderByDescending(m => m.CreatedAt).Take(500).OrderBy(m => m.CreatedAt), ct);
        return new ChatRoomDto(conv, msgs, otherBlockedByMe);
    }

    // ------------------------------------------------------------------ writing
    public async Task<ApiResult> Send(Guid conversationId, SendMessageRequest r, CancellationToken ct)
    {
        var text = (r.Text ?? "").Trim();
        if (text.Length == 0 && string.IsNullOrWhiteSpace(r.Media)) throw ApiException.Validation("text", "chat.emptyMessage");
        if (Blocked.Any(b => text.Contains(b, StringComparison.OrdinalIgnoreCase))) throw ApiException.Validation("text", "safety.blockedText");
        var c = await MyConversation(conversationId, ct);
        var now = _clock.UtcNow; var me = _a.UserId;
        if (c.Type == "private")
        {
            var otherId = await _db.ConversationMembers
                .Where(m => m.ConversationId == c.Id && m.UserId != me)
                .Select(m => m.UserId).FirstOrDefaultAsync(ct);
            if (otherId != Guid.Empty && await IsBlocked(me, otherId, ct))
                throw ApiException.NotFound("Conversation");
        }
        var msg = new ChatMessage { ConversationId = c.Id, SenderId = me, Text = text, TextEn = string.IsNullOrWhiteSpace(r.TextEn) ? null : r.TextEn.Trim(), MediaUrl = MediaReference.Validate(r.Media, "media"), CreatedAt = now, CreatedBy = me };
        _db.ChatMessages.Add(msg);
        c.LastMessageAt = now;
        var mem = await _db.ConversationMembers.FirstAsync(m => m.ConversationId == c.Id && m.UserId == me, ct);
        mem.LastReadAt = now;
        await _db.SaveChangesAsync(ct);
        return Created($"/api/v1/chat/conversations/{c.Id}", new IdDto(msg.Id));
    }

    public async Task<ApiResult> React(Guid messageId, ReactRequest r, CancellationToken ct)
    {
        var me = _a.UserId;
        var msg = await _db.ChatMessages.FirstOrDefaultAsync(m => m.Id == messageId, ct) ?? throw ApiException.NotFound("Message");
        await MyConversation(msg.ConversationId, ct);
        var cur = await _db.ChatReactions.FirstOrDefaultAsync(x => x.MessageId == messageId && x.UserId == me, ct);
        var emoji = r.Emoji?.Trim();
        if (string.IsNullOrEmpty(emoji) || cur?.Emoji == emoji) { if (cur != null) cur.IsDeleted = true; }
        else if (cur == null) _db.ChatReactions.Add(new ChatReaction { MessageId = messageId, UserId = me, Emoji = emoji, CreatedBy = me });
        else cur.Emoji = emoji;
        await _db.SaveChangesAsync(ct);
        return NoContent();
    }

    public async Task<List<PersonDto>> Contacts(CancellationToken ct)
    {
        var me = await _db.Users.FirstAsync(u => u.Id == _a.UserId, ct);
        IQueryable<User> q = _db.Users.Where(u => u.Id != me.Id && u.Status == "active");
        if (me.Role != Roles.Admin)
        {
            var fams = (await _a.ScopeAsync(ct)).FamilyIds;
            q = q.Where(u => u.Role == Roles.Admin || _db.FamilyMembers.Any(f => f.UserId == u.Id && fams.Contains(f.FamilyId)));
        }
        if (me.Role == Roles.Student) q = q.Where(u => u.Role != Roles.Student);
        return await q.OrderBy(u => u.DisplayName ?? u.FullName).Take(500).Select(u => new PersonDto(u.Id, u.DisplayName ?? u.FullName, u.Avatar, u.Role)).ToListAsync(ct);
    }

    public async Task<IdDto> StartPrivate(Guid otherId, CancellationToken ct)
    {
        var me = await _db.Users.FirstAsync(u => u.Id == _a.UserId, ct);
        var other = await _db.Users.FirstOrDefaultAsync(u => u.Id == otherId && u.Status == "active", ct) ?? throw ApiException.NotFound("User");
        if (!await CanChat(me, other, ct)) throw ApiException.Validation("otherId", "safety.chatNotAllowed");
        var existing = await _db.Conversations.Where(c => c.Type == "private"
            && _db.ConversationMembers.Any(m => m.ConversationId == c.Id && m.UserId == me.Id)
            && _db.ConversationMembers.Any(m => m.ConversationId == c.Id && m.UserId == otherId))
            .OrderByDescending(c => c.CreatedAt).Select(c => new { c.Id, c.CreatedAt }).FirstOrDefaultAsync(ct);
        if (existing != null)
        {
            // Reuse the open thread; once a message in it is under moderation review, starting a
            // chat begins a fresh thread instead of burying new messages under flagged history.
            var flagged = await _db.ContentReports.AnyAsync(r => r.TargetType == "chat_message" && r.Status == "open"
                && _db.ChatMessages.Any(m => m.Id == r.TargetId && m.ConversationId == existing.Id), ct);
            if (!flagged) return new IdDto(existing.Id);
        }
        var conv = new Conversation { Type = "private", CreatedBy = me.Id };
        _db.Conversations.Add(conv);
        _db.ConversationMembers.AddRange(new ConversationMember { ConversationId = conv.Id, UserId = me.Id }, new ConversationMember { ConversationId = conv.Id, UserId = otherId });
        await _db.SaveChangesAsync(ct);
        return new IdDto(conv.Id);
    }

    public async Task<IdDto> CreateGroup(CreateGroupRequest r, CancellationToken ct)
    {
        var me = await _db.Users.FirstAsync(u => u.Id == _a.UserId, ct);
        if (me.Role == Roles.Student) throw ApiException.Forbidden("Students cannot create groups.");
        if (string.IsNullOrWhiteSpace(r.Title)) throw ApiException.Validation("title", "chat.groupNeedsTitle");
        var ids = r.MemberIds.Append(me.Id).Distinct().ToList();
        if (ids.Count < 3) throw ApiException.Validation("memberIds", "chat.groupNeedsMembers");
        var users = await _db.Users.Where(u => ids.Contains(u.Id) && u.Status == "active").ToListAsync(ct);
        if (users.Count != ids.Count) throw ApiException.Validation("memberIds", "Unknown member.");
        if (users.Any(u => u.Role == Roles.Student) && !users.Any(u => u.Role != Roles.Student)) throw ApiException.Validation("memberIds", "safety.groupNeedsStaff");
        if (me.Role != Roles.Admin)
            foreach (var u in users.Where(u => u.Id != me.Id && u.Role != Roles.Admin))
                if (!await ShareFamily(me.Id, u.Id, ct)) throw ApiException.Validation("memberIds", "safety.chatNotAllowed");
        var conv = new Conversation { Type = "group", Title = r.Title.Trim(), TitleEn = string.IsNullOrWhiteSpace(r.TitleEn) ? null : r.TitleEn.Trim(), CreatedBy = me.Id };
        _db.Conversations.Add(conv);
        foreach (var id in ids) _db.ConversationMembers.Add(new ConversationMember { ConversationId = conv.Id, UserId = id });
        await _db.SaveChangesAsync(ct);
        return new IdDto(conv.Id);
    }

    public async Task<List<ChatMessageDto>> Search(string? q, CancellationToken ct)
    {
        q = q?.Trim();
        if (string.IsNullOrEmpty(q)) return new();
        var me = _a.UserId;
        var mine = _db.ConversationMembers.Where(m => m.UserId == me).Select(m => m.ConversationId);
        return await Messages(_db.ChatMessages.Where(m => mine.Contains(m.ConversationId) && (m.Text.Contains(q) || (m.TextEn != null && m.TextEn.Contains(q)))).OrderByDescending(m => m.CreatedAt).Take(100), ct);
    }
}
