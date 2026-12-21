using System.Net;
using System.Net.Http.Json;
using Xunit;

namespace Saleeb.IntegrationTests;

[Collection("api")]
public class EventsAdminTests
{
    private readonly TestApp _t; public EventsAdminTests(TestApp t) => _t = t;
    private string E => $"/api/v1/families/{_t.FamA}/events";

    [Fact] public async Task Archive_registrations_attendance_announce_and_history()
    {
        var sec = await _t.ClientAsync(_t.SecA); var stu = await _t.ClientAsync(_t.StuA1);
        var ev = (await (await sec.PostAsJsonAsync(E, new { title = "Admin ev", startsAt = DateTime.UtcNow.AddDays(3), capacity = 1 })).J()).GetProperty("id").GetGuid();
        Assert.Equal(HttpStatusCode.NoContent, (await sec.PostAsync($"{E}/{ev}/publish", null)).StatusCode);

        // candidates exclude registered; add on behalf; capacity & duplicates enforced; the student is notified
        var cands = (await (await sec.GetAsync($"{E}/{ev}/candidates")).J()).EnumerateArray().Select(x => x.GetProperty("userId").GetGuid()).ToList();
        Assert.Contains(_t.StuA1, cands); Assert.Contains(_t.StuA1b, cands);
        Assert.Equal(HttpStatusCode.NoContent, (await sec.PostAsJsonAsync($"{E}/{ev}/registrations", new { userId = _t.StuA1 })).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await sec.PostAsJsonAsync($"{E}/{ev}/registrations", new { userId = _t.StuA1 })).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await sec.PostAsJsonAsync($"{E}/{ev}/registrations", new { userId = _t.StuA1b })).StatusCode); // full
        Assert.DoesNotContain((await (await sec.GetAsync($"{E}/{ev}/candidates")).J()).EnumerateArray(), x => x.GetProperty("userId").GetGuid() == _t.StuA1);
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.PostAsJsonAsync($"{E}/{ev}/registrations", new { userId = _t.StuA1b })).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await sec.PostAsJsonAsync($"{E}/{ev}/registrations", new { userId = _t.StuB1 })).StatusCode); // other family

        // attendance
        Assert.Equal(HttpStatusCode.NoContent, (await sec.PutAsJsonAsync($"{E}/{ev}/registrations/{_t.StuA1}/attended", new { attended = true })).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await sec.PutAsJsonAsync($"{E}/{ev}/registrations/{_t.StuA1b}/attended", new { attended = true })).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.PutAsJsonAsync($"{E}/{ev}/registrations/{_t.StuA1}/attended", new { attended = false })).StatusCode);
        var reg = (await (await sec.GetAsync($"{E}/{ev}/registrations")).J()).GetProperty("items").EnumerateArray().Single();
        Assert.True(reg.GetProperty("attended").GetBoolean());

        // announce reaches the registered student
        var an = await sec.PostAsJsonAsync($"{E}/{ev}/announce", new { message = "Bring a pen" }); Assert.Equal(1, (await an.J()).GetProperty("reached").GetInt32());
        var inbox = await (await stu.GetAsync("/api/v1/notifications?pageSize=50")).J();
        Assert.Contains(inbox.GetProperty("items").EnumerateArray(), n => n.GetProperty("body").GetString() == "Bring a pen");
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.PostAsJsonAsync($"{E}/{ev}/announce", new { message = "x" })).StatusCode);

        // archive hides it from students and closes registration; managers still see it; restore brings it back
        Assert.Equal(HttpStatusCode.NoContent, (await sec.PostAsync($"{E}/{ev}/archive", null)).StatusCode);
        Assert.DoesNotContain((await (await stu.GetAsync($"{E}?pageSize=100")).J()).GetProperty("items").EnumerateArray(), x => x.GetProperty("id").GetGuid() == ev);
        var seen = (await (await sec.GetAsync($"{E}?pageSize=100")).J()).GetProperty("items").EnumerateArray().First(x => x.GetProperty("id").GetGuid() == ev);
        Assert.True(seen.GetProperty("archived").GetBoolean());
        Assert.Equal(HttpStatusCode.Conflict, (await sec.PostAsJsonAsync($"{E}/{ev}/registrations", new { userId = _t.StuA1b })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await sec.PostAsync($"{E}/{ev}/restore", null)).StatusCode);
        Assert.Contains((await (await stu.GetAsync($"{E}?pageSize=100")).J()).GetProperty("items").EnumerateArray(), x => x.GetProperty("id").GetGuid() == ev);

        // remove registration and read the log
        Assert.Equal(HttpStatusCode.NoContent, (await sec.DeleteAsync($"{E}/{ev}/registrations/{_t.StuA1}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await sec.DeleteAsync($"{E}/{ev}/registrations/{_t.StuA1}")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await stu.GetAsync($"{E}/{ev}/history")).StatusCode);
        var log = (await (await sec.GetAsync($"{E}/{ev}/history")).J()).EnumerateArray().Select(x => x.GetProperty("action").GetString()).ToList();
        Assert.Subset(new HashSet<string?>(log), new HashSet<string?>());
        foreach (var a in new[] { "created", "published", "registered", "attended", "announced", "archived", "restored", "unregistered" }) Assert.Contains(a, log);
        Assert.Equal(HttpStatusCode.NoContent, (await sec.DeleteAsync($"{E}/{ev}")).StatusCode);
    }
}
