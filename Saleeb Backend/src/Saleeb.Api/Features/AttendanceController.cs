using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Saleeb.Application.Common;
using Saleeb.Application.Features;
using System.ComponentModel.DataAnnotations;

namespace Saleeb.Api.Features;



/// <summary>Attendance: sessions per group, manual marking, signed QR check-in, policy, summary.</summary>
[ApiController, Route("api/v1"), Authorize, Produces("application/json")]
public sealed class AttendanceController : ControllerBase
{
    private readonly IAttendanceService _svc;
    public AttendanceController(IAttendanceService svc) => _svc = svc;


    /// <summary>Sessions in the caller's groups. Filters: groupId, status, from, to. Sort: scheduledAt (default desc) | title.</summary>
    [HttpGet("families/{familyId:guid}/attendance/sessions"), ProducesResponseType(typeof(PagedResult<SessionDto>), 200)]
    public async Task<PagedResult<SessionDto>> Sessions(Guid familyId, [FromQuery] PageQuery p, [FromQuery] Guid? groupId, [FromQuery] string? status, [FromQuery] DateTime? from, [FromQuery] DateTime? to, CancellationToken ct) => await _svc.Sessions(familyId, p, groupId, status, from, to, ct);


    /// <summary>Creates a session for a group the caller serves (secretary/admin: any group of the family).</summary>
    [HttpPost("families/{familyId:guid}/attendance/sessions"), ProducesResponseType(typeof(SessionDto), 201)]
    public async Task<IActionResult> CreateSession(Guid familyId, SessionWrite w, CancellationToken ct) => (await _svc.CreateSession(familyId, w, ct)).ToActionResult();


    /// <summary>Session with the roster of the group's students and their marks.</summary>
    [HttpGet("families/{familyId:guid}/attendance/sessions/{sessionId:guid}"), ProducesResponseType(typeof(SessionDetailDto), 200)]
    public async Task<SessionDetailDto> Session(Guid familyId, Guid sessionId, CancellationToken ct) => await _svc.Session(familyId, sessionId, ct);


    /// <summary>Closes the session (no more scans).</summary>
    [HttpPost("families/{familyId:guid}/attendance/sessions/{sessionId:guid}/close")]
    public async Task<IActionResult> Close(Guid familyId, Guid sessionId, CancellationToken ct) => (await _svc.Close(familyId, sessionId, ct)).ToActionResult();


    /// <summary>Re-opens a closed session (scans accepted again). Same rights as closing.</summary>
    [HttpPost("families/{familyId:guid}/attendance/sessions/{sessionId:guid}/reopen")]
    public async Task<IActionResult> Reopen(Guid familyId, Guid sessionId, CancellationToken ct) => (await _svc.Reopen(familyId, sessionId, ct)).ToActionResult();


    /// <summary>Marks (or corrects) a student's attendance manually: present | late | absent | excused. Points follow the policy and are corrected, never duplicated.</summary>
    [HttpPut("families/{familyId:guid}/attendance/sessions/{sessionId:guid}/records/{studentId:guid}"), ProducesResponseType(typeof(ScanResultDto), 200)]
    public async Task<ScanResultDto> Mark(Guid familyId, Guid sessionId, Guid studentId, MarkRequest r, CancellationToken ct) => await _svc.Mark(familyId, sessionId, studentId, r, ct);


    /// <summary>The signed QR payload a student shows to staff (valid for the family's `qrValiditySeconds`, default 60 s). Students only.</summary>
    [HttpGet("attendance/my-qr"), ProducesResponseType(typeof(QrDto), 200)]
    public async Task<QrDto> MyQr(CancellationToken ct) => await _svc.MyQr(ct);


    /// <summary>Check-in by scanning a student's QR (staff). The token is verified (signature + age); duplicates answer 409 `duplicate_attendance`.</summary>
    [HttpPost("attendance/scan"), ProducesResponseType(typeof(ScanResultDto), 200)]
    public async Task<ScanResultDto> Scan(ScanRequest r, CancellationToken ct) => await _svc.Scan(r, ct);


    /// <summary>The caller's own attendance history (students). Paginated, newest first.</summary>
    [HttpGet("attendance/my-history"), ProducesResponseType(typeof(PagedResult<MyAttendanceDto>), 200)]
    public async Task<PagedResult<MyAttendanceDto>> MyHistory([FromQuery] PageQuery p, CancellationToken ct) => await _svc.MyHistory(p, ct);


    /// <summary>Family attendance policy.</summary>
    [HttpGet("families/{familyId:guid}/attendance/policy"), ProducesResponseType(typeof(PolicyDto), 200)]
    public async Task<PolicyDto> GetPolicy(Guid familyId, CancellationToken ct) => await _svc.GetPolicy(familyId, ct);


    /// <summary>Updates the policy (secretary/admin).</summary>
    [HttpPut("families/{familyId:guid}/attendance/policy"), ProducesResponseType(typeof(PolicyDto), 200)]
    public async Task<PolicyDto> SetPolicy(Guid familyId, PolicyDto w, CancellationToken ct) => await _svc.SetPolicy(familyId, w, ct);


    /// <summary>Counts by status and the attendance rate for the caller's groups in a date range (present+late ÷ all records).</summary>
    [HttpGet("families/{familyId:guid}/attendance/summary"), ProducesResponseType(typeof(AttendanceSummaryDto), 200)]
    public async Task<AttendanceSummaryDto> Summary(Guid familyId, [FromQuery] DateTime? from, [FromQuery] DateTime? to, CancellationToken ct) => await _svc.Summary(familyId, from, to, ct);
}
