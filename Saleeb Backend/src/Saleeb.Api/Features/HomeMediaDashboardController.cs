using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using Saleeb.Api.Common;
using Saleeb.Application.Common;
using Saleeb.Application.Features;
using System.ComponentModel.DataAnnotations;
using System.Text.Json;

namespace Saleeb.Api.Features;



/// <summary>Dynamic home page: one editable draft and one published version per family, history with restore, and the aggregated student home.</summary>
[ApiController, Route("api/v1/families/{familyId:guid}/home"), Authorize, Produces("application/json")]
public sealed class HomeController : ControllerBase
{
    private readonly IHomeService _svc;
    public HomeController(IHomeService svc) => _svc = svc;


    /// <summary>The published home as the student sees it, plus live numbers (balance, points, open challenges/competitions, unread notifications, next 3 events). Students only.</summary>
    [HttpGet("me"), ProducesResponseType(typeof(StudentHomeDto), 200)]
    public async Task<StudentHomeDto> Me(Guid familyId, CancellationToken ct) => await _svc.Me(familyId, ct);


    /// <summary>The editable draft (home_page.view). Created from the published version on first access.</summary>
    [HttpGet("draft"), ProducesResponseType(typeof(HomeConfigDto), 200)]
    public async Task<HomeConfigDto> Draft(Guid familyId, CancellationToken ct) => await _svc.Draft(familyId, ct);


    /// <summary>Saves the draft (home_page.edit). Not visible to students until published.</summary>
    [HttpPut("draft"), ProducesResponseType(typeof(HomeConfigDto), 200)]
    public async Task<HomeConfigDto> SaveDraft(Guid familyId, HomeWrite w, CancellationToken ct) => await _svc.SaveDraft(familyId, w, ct);


    /// <summary>Publishes the draft (home_page.publish): replaces the live version and stores a history entry.</summary>
    [HttpPost("publish"), ProducesResponseType(typeof(HomeConfigDto), 200)]
    public async Task<HomeConfigDto> Publish(Guid familyId, CancellationToken ct) => await _svc.Publish(familyId, ct);


    /// <summary>Publication history, newest first (home_page.view_audit).</summary>
    [HttpGet("history"), ProducesResponseType(typeof(PagedResult<HomeHistoryDto>), 200)]
    public async Task<PagedResult<HomeHistoryDto>> History(Guid familyId, [FromQuery] PageQuery p, CancellationToken ct) => await _svc.History(familyId, p, ct);


    /// <summary>Restores a history entry into the draft (home_page.edit); publish afterwards to make it live.</summary>
    [HttpPost("history/{id:guid}/restore"), ProducesResponseType(typeof(HomeConfigDto), 200)]
    public async Task<HomeConfigDto> Restore(Guid familyId, Guid id, CancellationToken ct) => await _svc.Restore(familyId, id, ct);


    /// <summary>One history entry with its layout (home_page.view_audit) for previewing.</summary>
    [HttpGet("history/{id:guid}"), ProducesResponseType(typeof(HomeHistoryDto), 200)]
    public async Task<HomeHistoryDto> HistoryItem(Guid familyId, Guid id, CancellationToken ct) => await _svc.HistoryItem(familyId, id, ct);


    /// <summary>Approval-workflow state of the draft: status, step, who submitted, review notes, scheduled time.</summary>
    [HttpGet("workflow"), ProducesResponseType(typeof(HomeWorkflowDto), 200)]
    public async Task<HomeWorkflowDto> Workflow(Guid familyId, CancellationToken ct) => await _svc.Workflow(familyId, ct);


    /// <summary>Submits the draft for review (home_page.submit).</summary>
    [HttpPost("submit"), ProducesResponseType(typeof(HomeWorkflowDto), 200)]
    public async Task<HomeWorkflowDto> Submit(Guid familyId, CancellationToken ct) => await _svc.Submit(familyId, ct);


    /// <summary>Review step: approve | reject | requestChanges (home_page.review; not your own submission).</summary>
    [HttpPost("review"), ProducesResponseType(typeof(HomeWorkflowDto), 200)]
    public async Task<HomeWorkflowDto> Review(Guid familyId, HomeReviewWrite w, CancellationToken ct) => await _svc.Review(familyId, w.Decision, w.Comment, ct);


    /// <summary>Publishes the draft now, or at a future instant (home_page.publish / schedule).</summary>
    [HttpPost("schedule"), ProducesResponseType(typeof(HomeWorkflowDto), 200)]
    public async Task<HomeWorkflowDto> Schedule(Guid familyId, HomePublishWrite w, CancellationToken ct) => await _svc.PublishAt(familyId, w.At, ct);


    /// <summary>Cancels a waiting scheduled publish.</summary>
    [HttpDelete("schedule"), ProducesResponseType(typeof(HomeWorkflowDto), 200)]
    public async Task<HomeWorkflowDto> CancelSchedule(Guid familyId, CancellationToken ct) => await _svc.CancelSchedule(familyId, ct);


    /// <summary>Takes the live layout down (home_page.publish); the draft stays.</summary>
    [HttpPost("unpublish"), ProducesResponseType(typeof(HomeWorkflowDto), 200)]
    public async Task<HomeWorkflowDto> Unpublish(Guid familyId, CancellationToken ct) => await _svc.Unpublish(familyId, ct);


    /// <summary>Replaces the draft with the family's shipped default layout (edit + manage_layout).</summary>
    [HttpPost("reset"), ProducesResponseType(typeof(HomeConfigDto), 200)]
    public async Task<HomeConfigDto> Reset(Guid familyId, CancellationToken ct) => await _svc.ResetToDefault(familyId, ct);


    /// <summary>Admin: copies another family's live layout into this family's draft (nothing goes live).</summary>
    [HttpPost("copy-from/{fromFamilyId:guid}"), ProducesResponseType(typeof(HomeConfigDto), 200)]
    public async Task<HomeConfigDto> CopyFrom(Guid familyId, Guid fromFamilyId, CancellationToken ct) => await _svc.CopyFrom(familyId, fromFamilyId, ct);
}


/// <summary>Resolves a featured home reference (post/event/user/family) from live data; 204 when it no longer exists or is not visible to the caller.</summary>
[ApiController, Route("api/v1/home"), Authorize, Produces("application/json")]
public sealed class HomeResolveController : ControllerBase
{
    private readonly IHomeService _svc;
    public HomeResolveController(IHomeService svc) => _svc = svc;

    /// <summary>Items that can be featured: source = posts | events | users | families (the caller's family; the administrator sees all).</summary>
    [HttpGet("options"), ProducesResponseType(typeof(List<HomeRefOptionDto>), 200)]
    public async Task<List<HomeRefOptionDto>> Options([FromQuery] string source, CancellationToken ct) => await _svc.Options(source, ct);

    [HttpGet("resolve"), ProducesResponseType(typeof(HomeResolvedDto), 200)]
    public async Task<IActionResult> Resolve([FromQuery] string source, [FromQuery] string refId, CancellationToken ct) { var r = await _svc.Resolve(source, refId, ct); return r == null ? NoContent() : Ok(r); }
}


/// <summary>"About" screen content. Public to any signed-in user; edited by admins only.</summary>
[ApiController, Route("api/v1/about"), Authorize, Produces("application/json")]
public sealed class AboutController : ControllerBase
{
    private readonly IAboutService _svc;
    public AboutController(IAboutService svc) => _svc = svc;


    /// <summary>All entries ordered.</summary>
    [HttpGet, ProducesResponseType(typeof(List<AboutDto>), 200)]
    public async Task<List<AboutDto>> List(CancellationToken ct) => await _svc.List(ct);


    /// <summary>Creates or updates an entry by key (admin).</summary>
    [HttpPut, Authorize(Roles = Roles.Admin), ProducesResponseType(typeof(AboutDto), 200)]
    public async Task<AboutDto> Upsert(AboutWrite w, CancellationToken ct) => await _svc.Upsert(w, ct);


    /// <summary>Deletes an entry (admin).</summary>
    [HttpDelete("{id:guid}"), Authorize(Roles = Roles.Admin)]
    public async Task<IActionResult> Delete(Guid id, CancellationToken ct) => (await _svc.Delete(id, ct)).ToActionResult();
}



/// <summary>Staff dashboard summary for the caller's scope (reports.view). attendanceRate30d = present+late ÷ all records of closed sessions in the last 30 days (0 when none).</summary>
[ApiController, Route("api/v1/families/{familyId:guid}/dashboard"), Authorize, Produces("application/json")]
public sealed class DashboardController : ControllerBase
{
    private readonly IDashboardService _svc;
    public DashboardController(IDashboardService svc) => _svc = svc;


    /// <summary>Summary numbers.</summary>
    [HttpGet, ProducesResponseType(typeof(DashboardDto), 200)]
    public async Task<DashboardDto> Get(Guid familyId, CancellationToken ct) => await _svc.Get(familyId, ct);
}



/// <summary>Image/video upload (multipart). Files are validated by size, extension, declared type and magic bytes, and stored under a random name.</summary>
[ApiController, Route("api/v1/media"), Authorize, Produces("application/json")]
public sealed class MediaController : ControllerBase
{
    private readonly IMediaService _svc;
    public MediaController(IMediaService svc) => _svc = svc;
    private string BaseUrl => $"{Request.Scheme}://{Request.Host}";

    /// <summary>Uploads one file (form field `file`; optional `familyId`). Limits: images 5 MB, videos 50 MB (configurable under Storage). Students may upload images/videos only into their own family. Rate limited (policy "write").</summary>
    [HttpPost, RequestSizeLimit(60 * 1024 * 1024), Microsoft.AspNetCore.RateLimiting.EnableRateLimiting("write"), Consumes("multipart/form-data"), ProducesResponseType(typeof(MediaDto), 201)]
    public async Task<IActionResult> Upload(IFormFile file, [FromForm] Guid? familyId, CancellationToken ct)
    {
        await using var content = file?.OpenReadStream();
        var up = file == null ? null : new UploadedFile(file.FileName, file.ContentType, file.Length, content!);
        return (await _svc.Upload(up, familyId, BaseUrl, ct)).ToActionResult();
    }

    /// <summary>The caller's uploads (admins: all; filter familyId).</summary>
    [HttpGet, ProducesResponseType(typeof(PagedResult<MediaDto>), 200)]
    public async Task<PagedResult<MediaDto>> List([FromQuery] PageQuery p, [FromQuery] Guid? familyId, CancellationToken ct) => await _svc.List(p, familyId, BaseUrl, ct);

    /// <summary>Deletes an upload: the owner, or media.delete in its family. Removes the file.</summary>
    [HttpDelete("{id:guid}")]
    public async Task<IActionResult> Delete(Guid id, CancellationToken ct) => (await _svc.Delete(id, ct)).ToActionResult();
}


/// <summary>Who must approve family content (home layout, daily verses, ...) before it can go live. Read by content managers; changed by the administrator.</summary>
[ApiController, Route("api/v1/families/{familyId:guid}/content-policy"), Authorize, Produces("application/json")]
public sealed class ContentPolicyController : ControllerBase
{
    private readonly ContentStore _store; private readonly ContentAccess _acc; private readonly IAccessService _a;
    public ContentPolicyController(ContentStore store, ContentAccess acc, IAccessService a) { _store = store; _acc = acc; _a = a; }

    [HttpGet, ProducesResponseType(typeof(ContentPolicyDto), 200)]
    public async Task<ContentPolicyDto> Get(Guid familyId, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct); await _acc.RequireAsync(ContentAccess.Home, "view", familyId, ct);
        var p = await _store.PolicyAsync(familyId, ct); return new(p.Required, p.Chain.ToList());
    }

    /// <summary>The family's recent content changes (home layout, daily verse, introduction), newest first. Needs view_audit on the home page or the introduction module.</summary>
    [HttpGet("audit"), ProducesResponseType(typeof(List<ContentAuditDto>), 200)]
    public async Task<List<ContentAuditDto>> Audit(Guid familyId, [FromQuery] string? kind, [FromQuery] int limit, [FromServices] IAppDbContext db, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        if (!await _acc.CanAsync(ContentAccess.Home, "view_audit", familyId, ct) && !await _acc.CanAsync(ContentAccess.Intro, "view_audit", familyId, ct))
            throw ApiException.Forbidden("You may not view the content audit trail.");
        var kinds = new[] { "homeLayout", "dailyVerse", "introduction" };
        var q = db.ContentAudits.AsNoTracking().Where(x => x.FamilyId == familyId && kinds.Contains(x.Kind));
        if (!string.IsNullOrWhiteSpace(kind)) q = q.Where(x => x.Kind == kind);
        return await q.OrderByDescending(x => x.CreatedAt).Take(Math.Clamp(limit <= 0 ? 30 : limit, 1, 100))
            .Select(x => new ContentAuditDto(x.Kind, x.ContentId, x.ActorId.ToString(), x.Action, x.From, x.To, x.Detail, x.CreatedAt)).ToListAsync(ct);
    }

    [HttpPut, ProducesResponseType(typeof(ContentPolicyDto), 200)]
    public async Task<ContentPolicyDto> Put(Guid familyId, ContentPolicyDto w, CancellationToken ct)
    {
        await _a.EnsureFamilyAsync(familyId, ct);
        if (!(await _a.ScopeAsync(ct)).IsAdmin) throw ApiException.Forbidden("Only the administrator sets the approval policy.");
        var chain = w.Chain.Where(c => c is Roles.AssistantSecretary or Roles.Secretary).ToList();
        if (chain.Count != w.Chain.Count) throw ApiException.Validation("chain", "The chain may only contain assistant_secretary and secretary.");
        var before = await _store.PolicyAsync(familyId, ct);
        await _store.LogAsync("homeLayout", "policy", familyId, "policy_change", before.Required ? string.Join('>', before.Chain) : "off", w.Required ? string.Join('>', chain) : "off");
        await _store.SetSettingAsync(familyId, "policy", new System.Text.Json.Nodes.JsonObject { ["required"] = w.Required, ["chain"] = new System.Text.Json.Nodes.JsonArray(chain.Select(c => (System.Text.Json.Nodes.JsonNode?)c).ToArray()) }, ct);
        return new(w.Required, chain);
    }
}
