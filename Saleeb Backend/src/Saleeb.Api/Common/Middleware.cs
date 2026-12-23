using System.Diagnostics;
using System.Runtime.CompilerServices;
using System.Text.Json;
using Microsoft.AspNetCore.Mvc;
using Microsoft.IdentityModel.Tokens;

namespace Saleeb.Api.Common;

/// <summary>Shared RFC 7807 error writer used by the exception middleware, JWT challenge/forbidden events and the rate limiter.</summary>
public static class ProblemResponse
{
    public const string CorrelationHeader = "X-Correlation-Id";
    private static readonly JsonSerializerOptions JsonOptions = new(JsonSerializerDefaults.Web);

    /// <summary>Writes `{type,title,status,code,errors,traceId}` with `application/problem+json` and the matching correlation header.</summary>
    public static async Task WriteAsync(HttpContext ctx, int status, string code, string message, IDictionary<string, string[]>? errors = null, Action<HttpResponse>? configureHeaders = null)
    {
        if (ctx.Response.HasStarted) return;
        ctx.Response.Clear();
        ctx.Response.StatusCode = status;
        ctx.Response.ContentType = "application/problem+json";
        ctx.Response.Headers[CorrelationHeader] = ExceptionMiddleware.CorrelationId(ctx);
        configureHeaders?.Invoke(ctx.Response);
        var body = new Dictionary<string, object?>
        {
            ["type"] = $"https://httpstatuses.io/{status}",
            ["title"] = message,
            ["status"] = status,
            ["code"] = code,
            ["errors"] = errors,
            ["traceId"] = ExceptionMiddleware.CorrelationId(ctx),
        };
        await ctx.Response.WriteAsync(JsonSerializer.Serialize(body, JsonOptions));
    }
}

/// <summary>Maps a JWT authentication failure to the public error code, title and WWW-Authenticate value.</summary>
public static class JwtProblem
{
    public static (string Code, string Title, string WwwAuthenticate) Describe(Exception? failure)
    {
        if (failure == null) return ("unauthorized", "Authentication required.", "Bearer");
        if (IsExpired(failure)) return ("token_expired", "Access token expired.", "Bearer error=\"invalid_token\", error_description=\"The access token expired\"");
        return ("invalid_token", "Invalid access token.", "Bearer error=\"invalid_token\"");
    }

    private static bool IsExpired(Exception? ex) =>
        ex is SecurityTokenExpiredException
        || (ex is AggregateException ag && ag.InnerExceptions.Any(IsExpired))
        || (ex?.InnerException != null && IsExpired(ex.InnerException));
}

/// <summary>Converts exceptions to one predictable error format (RFC 7807 + code + errors + traceId).</summary>
public sealed class ExceptionMiddleware
{
    /// <summary>
    /// Correlation id used in every error body and the <c>X-Correlation-Id</c> header: the
    /// OpenTelemetry trace id while a span is active (the same value Serilog's span enricher
    /// writes to each log line), falling back to ASP.NET Core's request identifier for
    /// failures before instrumentation starts.
    /// </summary>
    internal static string CorrelationId(HttpContext ctx) => Activity.Current?.TraceId.ToString() ?? ctx.TraceIdentifier;

    private readonly RequestDelegate _next;
    private readonly ILogger<ExceptionMiddleware> _log;
    public ExceptionMiddleware(RequestDelegate next, ILogger<ExceptionMiddleware> log) { _next = next; _log = log; }

    // Expected domain failures and validation errors are caught here and mapped to problem
    // responses; do not let Visual Studio's .NET 9+ async user-unhandled-exception feature
    // pause the API when one of those exceptions crosses async framework frames to reach us.
    // Unexpected exceptions still break via Debugger.BreakForUserUnhandledException below.
    [DebuggerDisableUserUnhandledExceptions]
    [MethodImpl(MethodImplOptions.NoInlining)]
    public async Task Invoke(HttpContext ctx)
    {
        try { await _next(ctx); }
        catch (ApiException ex) { await Write(ctx, ex.Status, ex.Code, ex.Message, ex.Errors); }
        catch (Microsoft.EntityFrameworkCore.DbUpdateConcurrencyException) { await Write(ctx, 409, "concurrency_conflict", "The record was changed by someone else. Reload and try again.", null); }
        catch (BadHttpRequestException ex) { await Write(ctx, 400, "bad_request", ex.Message, null); }
        catch (JsonException ex) { await Write(ctx, 400, "bad_request", "Malformed JSON: " + ex.Message, null); }
        catch (Exception ex) when (ctx.RequestAborted.IsCancellationRequested)
        {
            // The caller went away (app closed, screen left, network dropped) and the request was
            // cancelled. SQL Server reports that as a SqlException ("Operation cancelled by user"),
            // not an OperationCanceledException, so match on the aborted request instead of the type.
            // Nothing to send and nothing went wrong on our side: no error log, no debugger break.
            _log.LogDebug("Request cancelled by the client: {Method} {Path} ({Error})", ctx.Request.Method, ctx.Request.Path, ex.GetType().Name);
            if (!ctx.Response.HasStarted) ctx.Response.StatusCode = 499;
        }
        catch (Exception ex)
        {
            Debugger.BreakForUserUnhandledException(ex);
            _log.LogError(ex, "Unhandled exception for {Method} {Path}", ctx.Request.Method, ctx.Request.Path);
            await Write(ctx, 500, "server_error", "An unexpected error occurred.", null);
        }
    }

    private static Task Write(HttpContext ctx, int status, string code, string message, IDictionary<string, string[]>? errors) =>
        ProblemResponse.WriteAsync(ctx, status, code, message, errors);
}

public static class ValidationFormat
{
    /// <summary>Model-state failures → same error shape (and content type) as ApiException.</summary>
    public static IActionResult Factory(ActionContext ctx)
    {
        var errors = ctx.ModelState.Where(e => e.Value!.Errors.Count > 0).ToDictionary(e => JsonNamingPolicy.CamelCase.ConvertName(e.Key), e => e.Value!.Errors.Select(x => string.IsNullOrEmpty(x.ErrorMessage) ? "Invalid value." : x.ErrorMessage).ToArray());
        return new ProblemResult(400, "validation", "Validation failed.", errors);
    }
}

/// <summary>
/// Writes the shared problem body directly instead of going through MVC content negotiation.
/// This keeps `application/problem+json` even on controllers annotated <c>[Produces("application/json")]</c>
/// (a plain <see cref="ObjectResult"/> is rewritten by that result filter).
/// </summary>
public sealed class ProblemResult : IActionResult
{
    private readonly int _status;
    private readonly string _code;
    private readonly string _message;
    private readonly IDictionary<string, string[]>? _errors;

    public ProblemResult(int status, string code, string message, IDictionary<string, string[]>? errors = null)
    { _status = status; _code = code; _message = message; _errors = errors; }

    public Task ExecuteResultAsync(ActionContext context) =>
        ProblemResponse.WriteAsync(context.HttpContext, _status, _code, _message, _errors);
}

/// <summary>Adds the request correlation id (the same value as error `traceId`) to every response, including errors written by middleware.</summary>
public sealed class CorrelationIdMiddleware
{
    private readonly RequestDelegate _next;
    public CorrelationIdMiddleware(RequestDelegate next) { _next = next; }

    public Task Invoke(HttpContext ctx)
    {
        ctx.Response.OnStarting(() =>
        {
            ctx.Response.Headers[ProblemResponse.CorrelationHeader] = ExceptionMiddleware.CorrelationId(ctx);
            return Task.CompletedTask;
        });
        return _next(ctx);
    }
}

/// <summary>Defensive response headers for an API that also serves user uploads (/media): no content sniffing, no framing, no referrer leakage.</summary>
public sealed class SecurityHeadersMiddleware
{
    private readonly RequestDelegate _next;
    public SecurityHeadersMiddleware(RequestDelegate next) { _next = next; }

    public Task Invoke(HttpContext ctx)
    {
        ctx.Response.OnStarting(() =>
        {
            var h = ctx.Response.Headers;
            h["X-Content-Type-Options"] = "nosniff";
            h["X-Frame-Options"] = "DENY";
            h["Referrer-Policy"] = "no-referrer";
            var path = ctx.Request.Path;
            var publicPage = path.StartsWithSegments("/swagger") || path.StartsWithSegments("/privacy") ||
                             path.StartsWithSegments("/terms") || path.StartsWithSegments("/community-standards") ||
                             path.StartsWithSegments("/account-deletion") || path.StartsWithSegments("/legal") ||
                             path.StartsWithSegments("/api/v1/public/account-deletion-requests");
            if (!path.StartsWithSegments("/swagger"))
            {
                h["Content-Security-Policy"] = publicPage
                    ? "default-src 'none'; style-src 'unsafe-inline'; form-action 'self'; frame-ancestors 'none'; base-uri 'none'"
                    : "default-src 'none'; frame-ancestors 'none'";
            }
            return Task.CompletedTask;
        });
        return _next(ctx);
    }
}
