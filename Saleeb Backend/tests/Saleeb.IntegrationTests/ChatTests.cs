using System.Net;
using System.Net.Http.Json;
using Microsoft.Extensions.DependencyInjection;
using Saleeb.Domain;
using Saleeb.Infrastructure.Persistence;

namespace Saleeb.IntegrationTests;

/// <summary>Chat: membership isolation and the child-safety rules live on the server.</summary>
[Collection("api")]
public class ChatTests
{
    private readonly TestApp _t; public ChatTests(TestApp t) => _t = t;

    [Fact] public async Task Students_cannot_chat_privately_with_each_other_but_can_with_family_staff()
    {
        var s = await _t.ClientAsync(_t.StuA1);
        Assert.Equal(HttpStatusCode.BadRequest, (await s.PostAsJsonAsync("/api/v1/chat/conversations/private", new { otherId = _t.StuA1b })).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await s.PostAsJsonAsync("/api/v1/chat/conversations/private", new { otherId = Guid.NewGuid() })).StatusCode);
        var r = await s.PostAsJsonAsync("/api/v1/chat/conversations/private", new { otherId = _t.SecA });
        Assert.Equal(HttpStatusCode.OK, r.StatusCode);
        var id = (await r.J()).GetProperty("id").GetGuid();
        // starting it again returns the same conversation
        Assert.Equal(id, (await (await s.PostAsJsonAsync("/api/v1/chat/conversations/private", new { otherId = _t.SecA })).J()).GetProperty("id").GetGuid());
        // a secretary of another family cannot reach this student
        var other = await _t.ClientAsync(_t.SecB);
        Assert.Equal(HttpStatusCode.BadRequest, (await other.PostAsJsonAsync("/api/v1/chat/conversations/private", new { otherId = _t.StuA1 })).StatusCode);
    }

    [Fact] public async Task Messages_reactions_read_markers_and_membership_isolation()
    {
        var s = await _t.ClientAsync(_t.StuA1); var sec = await _t.ClientAsync(_t.SecA); var outsider = await _t.ClientAsync(_t.StuB1);
        var id = (await (await s.PostAsJsonAsync("/api/v1/chat/conversations/private", new { otherId = _t.SecA })).J()).GetProperty("id").GetGuid();

        Assert.Equal(HttpStatusCode.BadRequest, (await s.PostAsJsonAsync($"/api/v1/chat/conversations/{id}/messages", new { text = "  " })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await s.PostAsJsonAsync($"/api/v1/chat/conversations/{id}/messages", new { text = "this is badword" })).StatusCode);
        var sent = await s.PostAsJsonAsync($"/api/v1/chat/conversations/{id}/messages", new { text = "hello father" });
        Assert.Equal(HttpStatusCode.Created, sent.StatusCode);
        var msgId = (await sent.J()).GetProperty("id").GetGuid();

        // the receiver sees 1 unread, opening the room clears it and marks the message read
        var list = await (await sec.GetAsync("/api/v1/chat/conversations")).J();
        Assert.Equal(1, list.EnumerateArray().First(c => c.GetProperty("id").GetGuid() == id).GetProperty("unread").GetInt32());
        var room = await (await sec.GetAsync($"/api/v1/chat/conversations/{id}")).J();
        Assert.Equal("hello father", room.GetProperty("messages")[0].GetProperty("text").GetString());
        list = await (await sec.GetAsync("/api/v1/chat/conversations")).J();
        Assert.Equal(0, list.EnumerateArray().First(c => c.GetProperty("id").GetGuid() == id).GetProperty("unread").GetInt32());
        var again = await (await s.GetAsync($"/api/v1/chat/conversations/{id}")).J();
        Assert.Equal(2, again.GetProperty("messages")[0].GetProperty("readBy").GetArrayLength());

        // reactions toggle
        Assert.Equal(HttpStatusCode.NoContent, (await sec.PutAsJsonAsync($"/api/v1/chat/messages/{msgId}/reaction", new { emoji = "👍" })).StatusCode);
        Assert.Single((await (await s.GetAsync($"/api/v1/chat/conversations/{id}")).J()).GetProperty("messages")[0].GetProperty("reactions").EnumerateObject());
        Assert.Equal(HttpStatusCode.NoContent, (await sec.PutAsJsonAsync($"/api/v1/chat/messages/{msgId}/reaction", new { emoji = "👍" })).StatusCode);
        Assert.Empty((await (await s.GetAsync($"/api/v1/chat/conversations/{id}")).J()).GetProperty("messages")[0].GetProperty("reactions").EnumerateObject());

        // a non-member sees nothing: 404, never 403
        Assert.Equal(HttpStatusCode.NotFound, (await outsider.GetAsync($"/api/v1/chat/conversations/{id}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await outsider.PostAsJsonAsync($"/api/v1/chat/conversations/{id}/messages", new { text = "x" })).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await outsider.PutAsJsonAsync($"/api/v1/chat/messages/{msgId}/reaction", new { emoji = "👍" })).StatusCode);
        Assert.Empty((await (await outsider.GetAsync("/api/v1/chat/search?q=hello")).J()).EnumerateArray());
        Assert.Single((await (await s.GetAsync("/api/v1/chat/search?q=hello")).J()).EnumerateArray());
    }

    [Fact] public async Task Chat_messages_can_be_reported_and_duplicate_reports_are_rejected()
    {
        var student = await _t.ClientAsync(_t.StuA1);
        var id = (await (await student.PostAsJsonAsync("/api/v1/chat/conversations/private", new { otherId = _t.SecA })).J()).GetProperty("id").GetGuid();
        var sent = await student.PostAsJsonAsync($"/api/v1/chat/conversations/{id}/messages", new { text = "Please review this message" });
        var messageId = (await sent.J()).GetProperty("id").GetGuid();

        var reportUrl = $"/api/v1/chat/families/{_t.FamA}/messages/{messageId}/report";
        Assert.Equal(HttpStatusCode.Created, (await student.PostAsJsonAsync(reportUrl, new { reason = "bullying" })).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await student.PostAsJsonAsync(reportUrl, new { reason = "bullying" })).StatusCode);

        var unrelated = await _t.ClientAsync(_t.StuB1);
        Assert.Equal(HttpStatusCode.NotFound, (await unrelated.PostAsJsonAsync(
            $"/api/v1/chat/families/{_t.FamB}/messages/{messageId}/report", new { reason = "spam" })).StatusCode);
    }

    [Fact] public async Task Blocking_a_chat_contact_prevents_new_private_chats_and_messages()
    {
        var student = await _t.ClientAsync(_t.StuA1);
        var id = (await (await student.PostAsJsonAsync("/api/v1/chat/conversations/private", new { otherId = _t.SecA })).J()).GetProperty("id").GetGuid();
        Assert.Equal(HttpStatusCode.OK, (await student.PutAsync($"/api/v1/community/blocks/{_t.SecA}", null)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await student.PostAsJsonAsync($"/api/v1/chat/conversations/{id}/messages", new { text = "Are you there?" })).StatusCode);
        var blockedRoom = await (await student.GetAsync($"/api/v1/chat/conversations/{id}")).J();
        Assert.True(blockedRoom.GetProperty("otherBlockedByMe").GetBoolean());
        Assert.Equal(HttpStatusCode.BadRequest, (await student.PostAsJsonAsync("/api/v1/chat/conversations/private", new { otherId = _t.SecA })).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await student.DeleteAsync($"/api/v1/community/blocks/{_t.SecA}")).StatusCode);
        var unblockedRoom = await (await student.GetAsync($"/api/v1/chat/conversations/{id}")).J();
        Assert.False(unblockedRoom.GetProperty("otherBlockedByMe").GetBoolean());
        Assert.Equal(HttpStatusCode.Created, (await student.PostAsJsonAsync($"/api/v1/chat/conversations/{id}/messages", new { text = "We can talk again" })).StatusCode);
    }

    [Fact] public async Task Room_returns_the_latest_500_messages_in_chronological_order()
    {
        var student = await _t.ClientAsync(_t.StuA1);
        var created = await student.PostAsJsonAsync("/api/v1/chat/conversations/private", new { otherId = _t.SecA });
        Assert.Equal(HttpStatusCode.OK, created.StatusCode);
        var id = (await created.J()).GetProperty("id").GetGuid();
        var start = DateTime.UtcNow.AddMinutes(-20);
        using (var scope = _t.Factory.Services.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
            db.ChatMessages.AddRange(Enumerable.Range(0, 501).Select(i => new ChatMessage
            {
                ConversationId = id,
                SenderId = _t.SecA,
                Text = $"message-{i:D3}",
                CreatedAt = start.AddSeconds(i),
                CreatedBy = _t.SecA
            }));
            await db.SaveChangesAsync();
        }

        var room = await (await student.GetAsync($"/api/v1/chat/conversations/{id}")).J();
        var messages = room.GetProperty("messages").EnumerateArray().ToArray();
        Assert.Equal(500, messages.Length);
        Assert.Equal("message-001", messages[0].GetProperty("text").GetString());
        Assert.Equal("message-500", messages[^1].GetProperty("text").GetString());
    }

    [Fact] public async Task Groups_need_staff_and_three_members_and_students_cannot_create_them()
    {
        var s = await _t.ClientAsync(_t.StuA1); var sec = await _t.ClientAsync(_t.SecA);
        Assert.Equal(HttpStatusCode.Forbidden, (await s.PostAsJsonAsync("/api/v1/chat/conversations/group", new { title = "g", memberIds = new[] { _t.StuA1b, _t.SecA } })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await sec.PostAsJsonAsync("/api/v1/chat/conversations/group", new { title = "g", memberIds = new[] { _t.StuA1 } })).StatusCode); // only 2 people
        var ok = await sec.PostAsJsonAsync("/api/v1/chat/conversations/group", new { title = "Family A", memberIds = new[] { _t.StuA1, _t.StuA1b } });
        Assert.Equal(HttpStatusCode.OK, ok.StatusCode);
        // a student of another family cannot be added by a family secretary
        Assert.Equal(HttpStatusCode.BadRequest, (await sec.PostAsJsonAsync("/api/v1/chat/conversations/group", new { title = "x", memberIds = new[] { _t.StuA1, _t.StuB1 } })).StatusCode);
        var contacts = await (await s.GetAsync("/api/v1/chat/contacts")).J();
        Assert.DoesNotContain(contacts.EnumerateArray(), p => p.GetProperty("role").GetString() == "student");
    }
}
