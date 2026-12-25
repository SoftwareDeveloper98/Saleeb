namespace Saleeb.Application.Common;

public static class Text
{
    /// <summary>Escapes LIKE wildcards so a search keyword is always treated literally.</summary>
    public static string Like(string q) => "%" + q.Trim().Replace("\\", "\\\\").Replace("%", "\\%").Replace("_", "\\_") + "%";
}
