using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;

namespace Saleeb.Api.Common;

/// <summary>Reads the caller from the validated JWT of the current request.</summary>
public sealed class HttpCurrentUser : ICurrentUser
{
    private readonly IHttpContextAccessor _http;
    public HttpCurrentUser(IHttpContextAccessor http) { _http = http; }

    public Guid UserId => Guid.TryParse(_http.HttpContext?.User.FindFirstValue(JwtRegisteredClaimNames.Sub) ?? _http.HttpContext?.User.FindFirstValue(ClaimTypes.NameIdentifier), out var g)
        ? g : throw new ApiException(401, "unauthorized", "Authentication required.");

    public string Role => _http.HttpContext?.User.FindFirstValue(ClaimTypes.Role) ?? throw new ApiException(401, "unauthorized", "Authentication required.");

    public bool IsAuthenticated => _http.HttpContext?.User.Identity?.IsAuthenticated == true;
}
