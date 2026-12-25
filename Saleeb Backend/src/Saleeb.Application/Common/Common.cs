using System.ComponentModel.DataAnnotations;
using System.Linq.Expressions;
using Microsoft.EntityFrameworkCore;

namespace Saleeb.Application.Common;

/// <summary>Paginated response used by every list endpoint.</summary>
public sealed class PagedResult<T>
{
    public IReadOnlyList<T> Items { get; init; } = Array.Empty<T>();
    public int Page { get; init; }
    public int PageSize { get; init; }
    public int TotalCount { get; init; }
    public int TotalPages { get; init; }
    public bool HasNext { get; init; }
    public bool HasPrevious { get; init; }
}

/// <summary>Common paging / searching / sorting query parameters.</summary>
public class PageQuery
{
    public const int MaxPageSize = 100;
    [Range(1, int.MaxValue)] public int Page { get; set; } = 1;
    [Range(1, MaxPageSize)] public int PageSize { get; set; } = 20;
    /// <summary>Free-text search keyword.</summary>
    public string? Q { get; set; }
    /// <summary>Sort field name (whitelisted per endpoint).</summary>
    public string? Sort { get; set; }
    /// <summary>asc | desc</summary>
    public string? Dir { get; set; }
    public bool Desc => string.Equals(Dir, "desc", StringComparison.OrdinalIgnoreCase);
}

public static class QueryExtensions
{
    /// <summary>Applies ordering (whitelist), paging and counts in the database. Never loads the whole table.</summary>
    public static async Task<PagedResult<TOut>> ToPagedAsync<TIn, TOut>(this IQueryable<TIn> q, PageQuery p, Expression<Func<TIn, TOut>> select, CancellationToken ct = default)
    {
        var page = Math.Max(1, p.Page);
        var size = Math.Clamp(p.PageSize, 1, PageQuery.MaxPageSize);
        var total = await q.CountAsync(ct);
        var items = await q.Skip((page - 1) * size).Take(size).Select(select).ToListAsync(ct);
        var pages = (int)Math.Ceiling(total / (double)size);
        return new PagedResult<TOut> { Items = items, Page = page, PageSize = size, TotalCount = total, TotalPages = pages, HasNext = page < pages, HasPrevious = page > 1 && pages > 0 };
    }

    /// <summary>Order by a whitelisted key; unknown sort keys are rejected with 400 (never injected into SQL).</summary>
    public static IQueryable<T> OrderByKey<T>(this IQueryable<T> q, PageQuery p, IReadOnlyDictionary<string, Expression<Func<T, object?>>> allowed, string defaultKey, bool defaultDesc = false)
    {
        var key = string.IsNullOrWhiteSpace(p.Sort) ? defaultKey : p.Sort!;
        if (!allowed.TryGetValue(key, out var expr))
            throw new ApiException(400, "validation", $"Unknown sort field '{key}'. Allowed: {string.Join(", ", allowed.Keys)}");
        var desc = string.IsNullOrWhiteSpace(p.Sort) ? defaultDesc : p.Desc;
        return desc ? q.OrderByDescending(expr) : q.OrderBy(expr);
    }
}

public static class PersistenceErrors
{
    /// <summary>
    /// True when SaveChanges failed because of a unique index or primary key (SQL Server 2601/2627,
    /// SQLite 2067/1555). Callers use it to map only duplicate-key races to a 409 instead of masking
    /// unrelated database failures.
    /// </summary>
    public static bool IsUniqueViolation(DbUpdateException ex)
    {
        for (Exception? e = ex; e != null; e = e.InnerException)
        {
            var typeName = e.GetType().FullName;
            if (typeName == "Microsoft.Data.SqlClient.SqlException")
            {
                if (e.GetType().GetProperty("Number")?.GetValue(e) is 2601 or 2627) return true;
            }
            else if (typeName == "Microsoft.Data.Sqlite.SqliteException")
            {
                if (e.GetType().GetProperty("SqliteExtendedErrorCode")?.GetValue(e) is 2067 or 1555) return true;
            }
        }
        for (Exception? e = ex; e != null; e = e.InnerException)
        {
            if (e.Message.Contains("duplicate key", StringComparison.OrdinalIgnoreCase)
                || e.Message.Contains("UNIQUE constraint failed", StringComparison.OrdinalIgnoreCase)) return true;
        }
        return false;
    }
}

/// <summary>Business exception translated to RFC 7807 by the global handler.</summary>
public class ApiException : Exception
{
    public int Status { get; }
    public string Code { get; }
    public IDictionary<string, string[]>? Errors { get; }
    public ApiException(int status, string code, string message, IDictionary<string, string[]>? errors = null) : base(message) { Status = status; Code = code; Errors = errors; }
    public static ApiException NotFound(string what = "Resource") => new(404, "not_found", $"{what} was not found.");
    public static ApiException Forbidden(string msg = "You are not allowed to perform this action.") => new(403, "forbidden", msg);
    public static ApiException Validation(string field, string message) => new(400, "validation", message, new Dictionary<string, string[]> { [field] = new[] { message } });
    public static ApiException Conflict(string msg, string code = "conflict") => new(409, code, msg);
}
