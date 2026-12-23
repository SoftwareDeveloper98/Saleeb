namespace Saleeb.Application.Features;

/// <summary>
/// Removes embedded EXIF/XMP/text metadata (GPS location, device identifiers, comments) from uploaded
/// images without touching the compressed image data. Files whose container cannot be parsed are
/// returned unchanged so legacy/odd exports are not corrupted.
/// </summary>
internal static class MediaMetadataSanitizer
{
    private static readonly byte[] PngSignature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];

    public static byte[] Sanitize(string ext, byte[] bytes) => ext switch
    {
        ".jpg" or ".jpeg" => StripJpeg(bytes),
        ".png" => StripPng(bytes),
        ".webp" => StripWebp(bytes),
        _ => bytes,
    };

    private static byte[] StripJpeg(byte[] b)
    {
        if (b.Length < 4 || b[0] != 0xFF || b[1] != 0xD8) return b;
        using var o = new MemoryStream(b.Length);
        o.WriteByte(0xFF); o.WriteByte(0xD8);
        var i = 2;
        var stripped = false;
        while (i + 1 < b.Length)
        {
            if (b[i] != 0xFF) return b;
            var marker = b[i + 1];
            if (marker == 0xFF) { i++; continue; } // fill byte
            if (marker == 0xDA || marker == 0xD9)
            {
                o.Write(b, i, b.Length - i);
                return stripped ? o.ToArray() : b;
            }
            if (marker == 0x01 || (marker >= 0xD0 && marker <= 0xD7))
            {
                o.Write(b, i, 2); i += 2; continue;
            }
            if (i + 4 > b.Length) return b;
            var segLen = (b[i + 2] << 8) | b[i + 3];
            if (segLen < 2 || i + 2 + segLen > b.Length) return b;
            // Keep JFIF (APP0), ICC profile (APP2) and Adobe (APP14); drop EXIF/XMP/IPTC/comments.
            var drop = marker == 0xFE || marker == 0xE1 || (marker >= 0xE3 && marker <= 0xED) || marker == 0xEF;
            if (drop) stripped = true;
            else o.Write(b, i, 2 + segLen);
            i += 2 + segLen;
        }
        return b;
    }

    private static byte[] StripPng(byte[] b)
    {
        if (b.Length < 8) return b;
        for (var k = 0; k < PngSignature.Length; k++)
            if (b[k] != PngSignature[k]) return b;
        using var o = new MemoryStream(b.Length);
        o.Write(b, 0, 8);
        var pos = 8;
        var stripped = false;
        var sawEnd = false;
        while (pos + 12 <= b.Length)
        {
            var length = (b[pos] << 24) | (b[pos + 1] << 16) | (b[pos + 2] << 8) | b[pos + 3];
            if (length < 0 || length > b.Length - pos - 12) return b;
            var type = System.Text.Encoding.ASCII.GetString(b, pos + 4, 4);
            var drop = type is "eXIf" or "tEXt" or "zTXt" or "iTXt" or "tIME";
            if (drop) stripped = true;
            else o.Write(b, pos, 12 + length);
            pos += 12 + length;
            if (type == "IEND") { sawEnd = true; break; }
        }
        if (!sawEnd || pos != b.Length) return b;
        return stripped ? o.ToArray() : b;
    }

    private static byte[] StripWebp(byte[] b)
    {
        if (b.Length < 12 || b[0] != 'R' || b[1] != 'I' || b[2] != 'F' || b[3] != 'F' || b[8] != 'W' || b[9] != 'E' || b[10] != 'B' || b[11] != 'P') return b;
        var riffSize = b[4] | (b[5] << 8) | (b[6] << 16) | (b[7] << 24);
        if (riffSize + 8 > b.Length) return b;
        using var payload = new MemoryStream(b.Length);
        var pos = 12;
        var stripped = false;
        while (pos + 8 <= b.Length)
        {
            var size = b[pos + 4] | (b[pos + 5] << 8) | (b[pos + 6] << 16) | (b[pos + 7] << 24);
            if (size < 0 || size > b.Length - pos - 8) return b;
            var padded = size + (size & 1);
            var available = Math.Min(padded, b.Length - pos - 8);
            var id = System.Text.Encoding.ASCII.GetString(b, pos, 4);
            if (id is "EXIF" or "XMP ")
            {
                stripped = true;
            }
            else
            {
                payload.Write(b, pos, 8 + available);
            }
            pos += 8 + available;
            if (available < padded) break;
        }
        if (pos != b.Length || !stripped) return b;
        if (payload.Length + 4 > int.MaxValue) return b;
        using var o = new MemoryStream((int)payload.Length + 12);
        o.Write(b, 0, 4);
        var newSize = (int)payload.Length + 4;
        o.WriteByte((byte)newSize); o.WriteByte((byte)(newSize >> 8)); o.WriteByte((byte)(newSize >> 16)); o.WriteByte((byte)(newSize >> 24));
        o.Write(b, 8, 4);
        payload.Position = 0;
        payload.CopyTo(o);
        return o.ToArray();
    }
}
