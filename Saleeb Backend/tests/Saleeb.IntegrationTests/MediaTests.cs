using System.Net;
using System.Net.Http.Json;

namespace Saleeb.IntegrationTests;

[Collection("api")]
public class MediaTests
{
    private readonly TestApp _t; public MediaTests(TestApp t) => _t = t;
    private static byte[] PngBytes() { var b = new byte[64]; new byte[] { 0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A }.CopyTo(b, 0); return b; }
    private static MultipartFormDataContent Form(byte[] bytes, string name, string mime)
    { var c = new MultipartFormDataContent(); var f = new ByteArrayContent(bytes); f.Headers.ContentType = new(mime); c.Add(f, "file", name); return c; }

    [Fact] public async Task Upload_list_and_delete_roundtrip_keeps_the_file_content_intact()
    {
        var admin = await _t.ClientAsync(_t.Admin);
        var up = await admin.PostAsync("/api/v1/media", Form(PngBytes(), "p.png", "image/png"));
        Assert.Equal(HttpStatusCode.Created, up.StatusCode);
        var dto = await up.J(); var url = dto.GetProperty("url").GetString()!; Assert.Contains("/media/", url);
        var served = await _t.Factory.CreateClient().GetByteArrayAsync(new Uri(url).AbsolutePath);
        Assert.Equal(PngBytes(), served);                                   // header bytes consumed for the magic check are written back
        var list = await (await admin.GetAsync("/api/v1/media")).J();
        Assert.Contains(list.GetProperty("items").EnumerateArray(), i => i.GetProperty("url").GetString() == url);
        Assert.Equal(HttpStatusCode.NoContent, (await admin.DeleteAsync("/api/v1/media/" + dto.GetProperty("id").GetGuid())).StatusCode);
    }

    [Fact] public async Task Rejects_wrong_magic_bytes_and_unsupported_types()
    {
        var admin = await _t.ClientAsync(_t.Admin);
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PostAsync("/api/v1/media", Form(new byte[64], "fake.png", "image/png"))).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await admin.PostAsync("/api/v1/media", Form(PngBytes(), "x.exe", "application/octet-stream"))).StatusCode);
    }
}
