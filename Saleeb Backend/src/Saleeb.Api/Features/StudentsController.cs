using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Saleeb.Application.Common;
using Saleeb.Application.Features;

namespace Saleeb.Api.Features;



/// <summary>Staff view of students (the "my students" list of a servant, all students of a family for a secretary).</summary>
[ApiController, Route("api/v1/students"), Authorize, Produces("application/json")]
public sealed class StudentsController : ControllerBase
{
    private readonly IStudentsService _svc;
    public StudentsController(IStudentsService svc) => _svc = svc;


    /// <summary>Students in the caller's scope. Filters: familyId, groupId. Search by name. Sort: name | joinedAt. Students themselves get 403.</summary>
    [HttpGet, ProducesResponseType(typeof(PagedResult<StudentRowDto>), 200)]
    public async Task<PagedResult<StudentRowDto>> List([FromQuery] PageQuery p, [FromQuery] Guid? familyId, [FromQuery] Guid? groupId, CancellationToken ct) => await _svc.List(p, familyId, groupId, ct);


    /// <summary>Student detail with attendance counts (present includes late).</summary>
    [HttpGet("{id:guid}"), ProducesResponseType(typeof(StudentDetailDto), 200)]
    public async Task<StudentDetailDto> Get(Guid id, CancellationToken ct) => await _svc.Get(id, ct);
}
