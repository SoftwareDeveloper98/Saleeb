using System.Net;
using System.Net.Http.Json;
using System.Text.Json;

namespace Saleeb.IntegrationTests;

/// <summary>Scripture module merged from Backend 2: Bible catalog/import, reading progress, bookmarks and Agpeya.</summary>
[Collection("api")]
public class ScriptureTests
{
    private readonly TestApp _t;
    public ScriptureTests(TestApp t) => _t = t;

    private static object ChapterInput(string bookCode, string bookName, int chapter, params (int Number, string Text)[] verses) =>
        new { edition = "TEST", bookCode, bookName, number = chapter, verses = verses.Select(v => new { number = v.Number, text = v.Text }) };

    [Fact]
    public async Task Import_catalog_and_reading_progress_flow()
    {
        var admin = await _t.ClientAsync();
        var student = await _t.ClientAsync(_t.StuA1);
        var otherStudent = await _t.ClientAsync(_t.StuA2);
        var anonymous = _t.Anonymous();

        // Only admins (or the configured importer) may import.
        Assert.Equal(HttpStatusCode.Unauthorized, (await anonymous.GetAsync($"/api/v1/bible/home/{_t.StuA1}")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await student.PostAsJsonAsync("/api/v1/bible/import/chapters",
            ChapterInput("JHN", "John", 3, (1, "For God so loved the world")))).StatusCode);

        // Validation and conflict behaviour preserved from Backend 2.
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PostAsJsonAsync("/api/v1/bible/import/chapters",
            ChapterInput("JHN", "John", 3, (1, " ")))).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PostAsJsonAsync("/api/v1/bible/import/chapters",
            new { edition = "TEST", bookCode = "JHN", bookName = "John", number = 3, verses = new[] { new { number = 1, text = "a" }, new { number = 1, text = "b" } } })).StatusCode);

        var import = await admin.PostAsJsonAsync("/api/v1/bible/import/chapters",
            ChapterInput("jhn", "John", 3, (1, "For God so loved the world"), (2, "That he gave his only Son")));
        Assert.True(import.StatusCode == HttpStatusCode.NoContent, await import.Content.ReadAsStringAsync());
        // importing a chapter twice in the same edition conflicts, a different book name for the code is invalid
        Assert.Equal(HttpStatusCode.Conflict, (await admin.PostAsJsonAsync("/api/v1/bible/import/chapters",
            ChapterInput("JHN", "John", 3, (1, "Again")))).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PostAsJsonAsync("/api/v1/bible/import/chapters",
            ChapterInput("JHN", "Another Gospel", 4, (1, "x")))).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await admin.PostAsJsonAsync("/api/v1/bible/import/chapters",
            ChapterInput("JHN", "John", 1, (1, "In the beginning was the Word")))).StatusCode);

        // Edition catalog endpoints.
        var books = await (await admin.GetAsync("/api/v1/bible/TEST/books")).J();
        Assert.Contains(books.EnumerateArray(), b => b.GetProperty("code").GetString() == "JHN" && b.GetProperty("name").GetString() == "John");
        var chapters = await (await admin.GetAsync("/api/v1/bible/TEST/books/jhn/chapters")).J();
        Assert.Equal(new[] { 1, 3 }, chapters.EnumerateArray().Select(x => x.GetInt32()).ToArray());
        var editionChapter = await (await admin.GetAsync("/api/v1/bible/TEST/books/JHN/chapters/3")).J();
        Assert.Equal(3, editionChapter.GetProperty("number").GetInt32());
        Assert.Equal(2, editionChapter.GetProperty("verses").GetArrayLength());
        Assert.Equal(HttpStatusCode.NotFound, (await admin.GetAsync("/api/v1/bible/TEST/books/JHN/chapters/99")).StatusCode);

        // Reading home and ownership: a user may only read their own progress.
        var home0 = await (await student.GetAsync($"/api/v1/bible/home/{_t.StuA1}")).J();
        var jhn = home0.GetProperty("books").EnumerateArray().Single(b => b.GetProperty("code").GetString() == "JHN");
        Assert.Equal("يوحنا", jhn.GetProperty("nameAr").GetString());
        Assert.Equal("John", jhn.GetProperty("nameEn").GetString());
        Assert.Equal(2, jhn.GetProperty("chapters").GetInt32());
        Assert.Equal(43, jhn.GetProperty("order").GetInt32());
        Assert.False(jhn.GetProperty("isOldTestament").GetBoolean());
        Assert.Contains("JHN", home0.GetProperty("available").EnumerateArray().Select(x => x.GetString()));
        Assert.Equal(JsonValueKind.Null, home0.GetProperty("lastRead").ValueKind);
        Assert.Equal(HttpStatusCode.Forbidden, (await otherStudent.GetAsync($"/api/v1/bible/home/{_t.StuA1}")).StatusCode);

        // Chapter passage of the current edition returns the verses as text strings (201 like Backend 2).
        var passage = await student.PostAsJsonAsync("/api/v1/bible/chapter", new { bookCode = "JHN", chapter = 3 });
        Assert.Equal(HttpStatusCode.Created, passage.StatusCode);
        var passageJson = await passage.J();
        Assert.Equal("JHN", passageJson.GetProperty("book").GetProperty("code").GetString());
        Assert.Equal(new[] { "For God so loved the world", "That he gave his only Son" },
            passageJson.GetProperty("verses").EnumerateArray().Select(x => x.GetString()).ToArray());
        Assert.Equal(HttpStatusCode.NotFound, (await student.PostAsJsonAsync("/api/v1/bible/chapter", new { bookCode = "JHN", chapter = 99 })).StatusCode);

        // Search.
        Assert.Equal(HttpStatusCode.BadRequest, (await student.GetAsync("/api/v1/bible/search?query=")).StatusCode);
        var hits = await (await student.GetAsync("/api/v1/bible/search?query=God&page=1")).J();
        Assert.Single(hits.EnumerateArray());
        Assert.Equal("JHN", hits[0].GetProperty("ref").GetProperty("bookCode").GetString());
        Assert.Equal(3, hits[0].GetProperty("ref").GetProperty("chapter").GetInt32());
        Assert.Equal(1, hits[0].GetProperty("ref").GetProperty("verse").GetInt32());

        // Bookmarks: check, toggle on, list, toggle off. A chapter completion mark is not a bookmark.
        var checkUrl = $"/api/v1/bible/is-bookmarked/{_t.StuA1}?bookCode=JHN&chapter=3&verse=1";
        Assert.False((await (await student.GetAsync(checkUrl)).J()).GetBoolean());
        Assert.Equal(HttpStatusCode.NoContent, (await student.PutAsJsonAsync($"/api/v1/bible/toggle-bookmark/{_t.StuA1}",
            new { @ref = new { bookCode = "JHN", chapter = 3, verse = 1 } })).StatusCode);
        Assert.True((await (await student.GetAsync(checkUrl)).J()).GetBoolean());
        var bookmarkResponse = await student.PostAsync($"/api/v1/bible/bookmarks/{_t.StuA1}", null);
        Assert.Equal(HttpStatusCode.Created, bookmarkResponse.StatusCode);
        var bookmarks = await bookmarkResponse.J();
        Assert.Single(bookmarks.EnumerateArray());
        Assert.Equal("For God so loved the world", bookmarks[0].GetProperty("text").GetString());
        Assert.Equal(HttpStatusCode.NoContent, (await student.PutAsJsonAsync($"/api/v1/bible/mark-read/{_t.StuA1}",
            new { bookCode = "JHN", chapter = 3 })).StatusCode);
        var bookmarksAfterRead = await (await student.PostAsync($"/api/v1/bible/bookmarks/{_t.StuA1}", null)).J();
        Assert.Single(bookmarksAfterRead.EnumerateArray());
        Assert.Equal(HttpStatusCode.NoContent, (await student.PutAsJsonAsync($"/api/v1/bible/toggle-bookmark/{_t.StuA1}",
            new { @ref = new { bookCode = "JHN", chapter = 3, verse = 1 } })).StatusCode);
        Assert.False((await (await student.GetAsync(checkUrl)).J()).GetBoolean());
        Assert.Equal(HttpStatusCode.Forbidden, (await otherStudent.PutAsJsonAsync($"/api/v1/bible/toggle-bookmark/{_t.StuA1}",
            new { @ref = new { bookCode = "JHN", chapter = 3, verse = 1 } })).StatusCode);

        // Reading home now reports the completed chapter and last read reference.
        var home1 = await (await student.GetAsync($"/api/v1/bible/home/{_t.StuA1}")).J();
        var readChapters = home1.GetProperty("readChapters").GetProperty("JHN").EnumerateArray().Select(x => x.GetInt32()).ToArray();
        Assert.Equal(new[] { 3 }, readChapters);
        Assert.Equal("JHN", home1.GetProperty("lastRead").GetProperty("bookCode").GetString());
        Assert.Equal(3, home1.GetProperty("lastRead").GetProperty("chapter").GetInt32());
        // another student has no progress in the same edition
        var homeOther = await (await otherStudent.GetAsync($"/api/v1/bible/home/{_t.StuA2}")).J();
        Assert.False(homeOther.GetProperty("readChapters").TryGetProperty("JHN", out _));
    }

    [Fact]
    public async Task Agpeya_lists_seven_hours_and_serves_only_configured_prayers()
    {
        var client = await _t.ClientAsync(_t.StuA1);
        Assert.Equal(HttpStatusCode.Unauthorized, (await _t.Anonymous().PostAsync("/api/v1/agpeya/hours", null)).StatusCode);

        var response = await client.PostAsync("/api/v1/agpeya/hours", null);
        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        var hours = await response.J();
        Assert.Equal(new[] { "prime", "terce", "sext", "none", "vespers", "compline", "midnight" },
            hours.EnumerateArray().Select(h => h.GetProperty("id").GetString()).ToArray());
        Assert.True(hours[0].GetProperty("hasText").GetBoolean());
        Assert.False(hours[1].GetProperty("hasText").GetBoolean());

        var prime = await client.PostAsync("/api/v1/agpeya/prayer/prime", null);
        Assert.Equal(HttpStatusCode.Created, prime.StatusCode);
        var prayer = await prime.J();
        Assert.Equal("Agpeya (test)", prayer.GetProperty("source").GetString());
        Assert.Equal("Introduction", prayer.GetProperty("sections")[0].GetProperty("title").GetString());
        Assert.Equal(2, prayer.GetProperty("sections")[0].GetProperty("paragraphs").GetArrayLength());
        Assert.Equal(HttpStatusCode.NotFound, (await client.PostAsync("/api/v1/agpeya/prayer/terce", null)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await client.PostAsync("/api/v1/agpeya/prayer/unknown", null)).StatusCode);
    }
}
