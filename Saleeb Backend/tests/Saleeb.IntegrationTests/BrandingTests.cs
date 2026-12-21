using System.Net;
using System.Net.Http.Json;

namespace Saleeb.IntegrationTests;

[Collection("api")]
public class BrandingTests
{
    private readonly TestApp _t; public BrandingTests(TestApp t) => _t = t;

    // A PNG whose header says w x h (the server validates header + size, which is all this test needs).
    private static byte[] Png(int w, int h)
    {
        var b = new byte[64];
        new byte[] { 0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 13, (byte)'I', (byte)'H', (byte)'D', (byte)'R' }.CopyTo(b, 0);
        b[16] = (byte)(w >> 24); b[17] = (byte)(w >> 16); b[18] = (byte)(w >> 8); b[19] = (byte)w;
        b[20] = (byte)(h >> 24); b[21] = (byte)(h >> 16); b[22] = (byte)(h >> 8); b[23] = (byte)h;
        return b;
    }
    private static MultipartFormDataContent Form(byte[] bytes, string name)
    { var c = new MultipartFormDataContent(); var f = new ByteArrayContent(bytes); f.Headers.ContentType = new("image/png"); c.Add(f, "file", name); return c; }

    [Fact] public async Task Branding_is_public_with_defaults_and_admin_only_to_change()
    {
        var anon = _t.Factory.CreateClient();
        var g = await anon.GetAsync("/api/v1/branding");
        Assert.Equal(HttpStatusCode.OK, g.StatusCode);
        var j = await g.J();
        Assert.Equal("أسرة صليب", j.GetProperty("name").GetString());
        Assert.Equal("على الله", j.GetProperty("subtitle").GetString());
        Assert.Equal(System.Text.Json.JsonValueKind.Null, j.GetProperty("logoUrl").ValueKind);

        Assert.Equal(HttpStatusCode.Unauthorized, (await anon.PutAsJsonAsync("/api/v1/branding", new { name = "x", subtitle = "y" })).StatusCode);
        var sec = await _t.ClientAsync(_t.SecA);
        Assert.Equal(HttpStatusCode.Forbidden, (await sec.PutAsJsonAsync("/api/v1/branding", new { name = "x", subtitle = "y" })).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await sec.PutAsync("/api/v1/branding/logo", Form(Png(128, 128), "l.png"))).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await sec.DeleteAsync("/api/v1/branding")).StatusCode);
    }

    [Fact] public async Task Admin_updates_name_subtitle_and_logo_and_can_reset()
    {
        var admin = await _t.ClientAsync(_t.Admin);
        var anon = _t.Factory.CreateClient();
        var v0 = (await (await anon.GetAsync("/api/v1/branding")).J()).GetProperty("version").GetString();

        var s = await admin.PutAsJsonAsync("/api/v1/branding", new { name = "  اسم جديد ", subtitle = "عنوان" });
        Assert.Equal(HttpStatusCode.OK, s.StatusCode);
        Assert.Equal("اسم جديد", (await s.J()).GetProperty("name").GetString());
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PutAsJsonAsync("/api/v1/branding", new { name = "   ", subtitle = "x" })).StatusCode);

        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PutAsync("/api/v1/branding/logo", Form(Png(16, 16), "tiny.png"))).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PutAsync("/api/v1/branding/logo", Form(new byte[100], "fake.png"))).StatusCode);
        var up = await admin.PutAsync("/api/v1/branding/logo", Form(Png(256, 256), "logo.png"));
        Assert.Equal(HttpStatusCode.OK, up.StatusCode);
        var url1 = (await up.J()).GetProperty("logoUrl").GetString();
        Assert.Contains("/media/branding-", url1);
        var up2 = await admin.PutAsync("/api/v1/branding/logo", Form(Png(300, 200), "logo2.png"));
        var url2 = (await up2.J()).GetProperty("logoUrl").GetString();
        Assert.NotEqual(url1, url2);

        var now = await (await anon.GetAsync("/api/v1/branding")).J();
        Assert.Equal("اسم جديد", now.GetProperty("name").GetString());
        Assert.Equal(url2, now.GetProperty("logoUrl").GetString());
        Assert.NotEqual(v0, now.GetProperty("version").GetString());

        var r = await (await admin.DeleteAsync("/api/v1/branding")).J();
        Assert.Equal("أسرة صليب", r.GetProperty("name").GetString());
        Assert.Equal("على الله", r.GetProperty("subtitle").GetString());
        Assert.Equal(System.Text.Json.JsonValueKind.Null, r.GetProperty("logoUrl").ValueKind);
    }
}
