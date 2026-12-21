namespace Saleeb.Application.Branding;

public static class ImageInspector
{
    /// <summary>Width/height read from the file header (which also proves the bytes are really that image type). Null = not a valid image.</summary>
    public static (int w, int h)? Size(byte[] b, string ext)
    {
        try
        {
            if (ext == ".png")
            {
                if (b.Length < 24 || b[0] != 0x89 || b[1] != 0x50 || b[2] != 0x4E || b[3] != 0x47) return null;
                return (b[16] << 24 | b[17] << 16 | b[18] << 8 | b[19], b[20] << 24 | b[21] << 16 | b[22] << 8 | b[23]);
            }
            if (ext is ".jpg" or ".jpeg")
            {
                if (b.Length < 4 || b[0] != 0xFF || b[1] != 0xD8) return null;
                var i = 2;
                while (i + 9 < b.Length)
                {
                    if (b[i] != 0xFF) { i++; continue; }
                    var m = b[i + 1];
                    if (m == 0xFF) { i++; continue; }
                    if (m is 0xD8 or 0x01 || (m >= 0xD0 && m <= 0xD7)) { i += 2; continue; }
                    var len = b[i + 2] << 8 | b[i + 3];
                    if (m is >= 0xC0 and <= 0xCF && m is not (0xC4 or 0xC8 or 0xCC)) return (b[i + 7] << 8 | b[i + 8], b[i + 5] << 8 | b[i + 6]);
                    i += 2 + len;
                }
                return null;
            }
            if (ext == ".webp")
            {
                if (b.Length < 30 || b[0] != 'R' || b[1] != 'I' || b[2] != 'F' || b[3] != 'F' || b[8] != 'W' || b[9] != 'E' || b[10] != 'B' || b[11] != 'P') return null;
                if (b[12] == 'V' && b[13] == 'P' && b[14] == '8' && b[15] == 'X') return ((b[24] | b[25] << 8 | b[26] << 16) + 1, (b[27] | b[28] << 8 | b[29] << 16) + 1);
                if (b[12] == 'V' && b[13] == 'P' && b[14] == '8' && b[15] == ' ') return ((b[26] | b[27] << 8) & 0x3FFF, (b[28] | b[29] << 8) & 0x3FFF);
                if (b[12] == 'V' && b[13] == 'P' && b[14] == '8' && b[15] == 'L') { var v = (uint)(b[21] | b[22] << 8 | b[23] << 16) | (uint)b[24] << 24; return ((int)(v & 0x3FFF) + 1, (int)((v >> 14) & 0x3FFF) + 1); }
            }
        }
        catch (IndexOutOfRangeException) { }
        return null;
    }
}
