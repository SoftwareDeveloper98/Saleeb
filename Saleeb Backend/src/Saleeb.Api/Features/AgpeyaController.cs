using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Saleeb.Application.Features.Scripture;

namespace Saleeb.Api.Features;

/// <summary>
/// The seven Agpeya hours and their configured prayers (merged from Backend 2). Requires a signed-in account.
/// </summary>
[ApiController, Route("api/v1/agpeya"), Authorize, Produces("application/json")]
public sealed class AgpeyaController : ControllerBase
{
    private readonly IAgpeyaService _svc;
    public AgpeyaController(IAgpeyaService svc) => _svc = svc;

    /// <summary>The seven hours with <c>hasText</c> telling the client which prayers are available. Returns 201 like Backend 2.</summary>
    [HttpPost("hours")]
    public ActionResult<IReadOnlyList<AgpeyaHourDto>> Hours() => StatusCode(StatusCodes.Status201Created, _svc.Hours());

    /// <summary>One hour's prayer; 404 while no authorized text has been configured.</summary>
    [HttpPost("prayer/{hourId}")]
    public ActionResult<AgpeyaPrayerDto> Prayer(string hourId)
    {
        var prayer = _svc.Prayer(hourId);
        return prayer is null ? NotFound() : StatusCode(StatusCodes.Status201Created, prayer);
    }
}
