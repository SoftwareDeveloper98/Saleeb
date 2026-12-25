using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Features.Scripture;
using Saleeb.Application.Modules.Scripture;

namespace Saleeb.Api.Features;

/// <summary>
/// The seven Agpeya hours and their configured prayers (merged from Backend 2). Requires a signed-in account.
/// </summary>
[ApiController, Route("api/v1/agpeya"), Authorize, Produces("application/json")]
public sealed class AgpeyaController : ControllerBase
{
    private readonly IMessenger _messenger;
    public AgpeyaController(IMessenger messenger) => _messenger = messenger;

    /// <summary>The seven hours with <c>hasText</c> telling the client which prayers are available. Returns 201 like Backend 2.</summary>
    [HttpPost("hours")]
    public async Task<ActionResult<IReadOnlyList<AgpeyaHourDto>>> Hours()
    {
        var result = await _messenger.Send(new AgpeyaHoursRequest());
        return StatusCode(StatusCodes.Status201Created, result);
    }

    /// <summary>One hour's prayer; 404 while no authorized text has been configured.</summary>
    [HttpPost("prayer/{hourId}")]
    public async Task<ActionResult<AgpeyaPrayerDto>> Prayer(string hourId)
    {
        var prayer = await _messenger.Send(new AgpeyaPrayerRequest(hourId));
        return prayer is null ? NotFound() : StatusCode(StatusCodes.Status201Created, prayer);
    }
}
