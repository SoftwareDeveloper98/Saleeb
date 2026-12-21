using Microsoft.AspNetCore.Mvc;

namespace Saleeb.Api.Common;

public static class ApiResultExtensions
{
    /// <summary>Maps an application-layer result to the HTTP response (same status codes / bodies / Location headers as before the extraction).</summary>
    public static IActionResult ToActionResult(this ApiResult r) => r.Status switch
    {
        204 => new NoContentResult(),
        201 when r.Location != null => new CreatedResult(r.Location, r.Body),
        200 when r.Body == null => new OkResult(),
        200 => new OkObjectResult(r.Body),
        _ => new ObjectResult(r.Body) { StatusCode = r.Status },
    };
}
