namespace Saleeb.Application.Common;

/// <summary>Transport-neutral outcome of a use case that is not a plain 200 (201 Created, 204 No Content, custom status). The API layer maps it to an HTTP response.</summary>
public sealed record ApiResult(int Status, object? Body = null, string? Location = null)
{
    public static ApiResult Created(string location, object body) => new(201, body, location);
    public static ApiResult NoContent() => new(204);
    public static ApiResult StatusCode(int status, object? body) => new(status, body);
    public static ApiResult Ok(object? body = null) => new(200, body);
}

/// <summary>Base class of application services: lets use-case code say Created(...)/NoContent() without knowing about HTTP.</summary>
public abstract class ServiceBase
{
    protected static ApiResult Created(string location, object body) => ApiResult.Created(location, body);
    protected static ApiResult NoContent() => ApiResult.NoContent();
    protected static ApiResult StatusCode(int status, object? body) => ApiResult.StatusCode(status, body);
    protected static ApiResult Ok(object? body = null) => ApiResult.Ok(body);
}
