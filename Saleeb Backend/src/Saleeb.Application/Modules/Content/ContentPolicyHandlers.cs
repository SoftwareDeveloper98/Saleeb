using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Features;

namespace Saleeb.Application.Modules.Content;

public sealed record ContentPolicyGetRequest(Guid familyId) : IRequest<ContentPolicyDto>;

public sealed class ContentPolicyGetHandler(ContentStore store, ContentAccess access, IAccessService scope)
    : IRequestHandler<ContentPolicyGetRequest, ContentPolicyDto>
{
    public async Task<ContentPolicyDto> Handle(ContentPolicyGetRequest request, CancellationToken ct)
    {
        await scope.EnsureFamilyAsync(request.familyId, ct);
        await access.RequireAsync(ContentAccess.Home, "view", request.familyId, ct);
        var p = await store.PolicyAsync(request.familyId, ct);
        return new(p.Required, p.Chain.ToList());
    }
}

public sealed record ContentPolicyAuditRequest(Guid familyId, string? kind, int limit) : IRequest<List<ContentAuditDto>>;

public sealed class ContentPolicyAuditHandler(IContentDbContext db, ContentAccess access, IAccessService scope)
    : IRequestHandler<ContentPolicyAuditRequest, List<ContentAuditDto>>
{
    public async Task<List<ContentAuditDto>> Handle(ContentPolicyAuditRequest request, CancellationToken ct)
    {
        await scope.EnsureFamilyAsync(request.familyId, ct);
        if (!await access.CanAsync(ContentAccess.Home, "view_audit", request.familyId, ct)
            && !await access.CanAsync(ContentAccess.Intro, "view_audit", request.familyId, ct))
            throw ApiException.Forbidden("You may not view the content audit trail.");
        var kinds = new[] { "homeLayout", "dailyVerse", "introduction" };
        var q = db.ContentAudits.AsNoTracking().Where(x => x.FamilyId == request.familyId && kinds.Contains(x.Kind));
        if (!string.IsNullOrWhiteSpace(request.kind)) q = q.Where(x => x.Kind == request.kind);
        return await q.OrderByDescending(x => x.CreatedAt).Take(Math.Clamp(request.limit <= 0 ? 30 : request.limit, 1, 100))
            .Select(x => new ContentAuditDto(x.Kind, x.ContentId, x.ActorId.ToString(), x.Action, x.From, x.To, x.Detail, x.CreatedAt)).ToListAsync(ct);
    }
}

public sealed record ContentPolicySetRequest(Guid familyId, ContentPolicyDto policy) : IRequest<ContentPolicyDto>;

public sealed class ContentPolicySetHandler(ContentStore store, IAccessService scope)
    : IRequestHandler<ContentPolicySetRequest, ContentPolicyDto>
{
    public async Task<ContentPolicyDto> Handle(ContentPolicySetRequest request, CancellationToken ct)
    {
        await scope.EnsureFamilyAsync(request.familyId, ct);
        if (!(await scope.ScopeAsync(ct)).IsAdmin) throw ApiException.Forbidden("Only the administrator sets the approval policy.");
        var chain = request.policy.Chain.Where(c => c is Roles.AssistantSecretary or Roles.Secretary).ToList();
        if (chain.Count != request.policy.Chain.Count) throw ApiException.Validation("chain", "The chain may only contain assistant_secretary and secretary.");
        var before = await store.PolicyAsync(request.familyId, ct);
        await store.LogAsync("homeLayout", "policy", request.familyId, "policy_change",
            before.Required ? string.Join('>', before.Chain) : "off",
            request.policy.Required ? string.Join('>', chain) : "off");
        await store.SetSettingAsync(request.familyId, "policy", new System.Text.Json.Nodes.JsonObject
        {
            ["required"] = request.policy.Required,
            ["chain"] = new System.Text.Json.Nodes.JsonArray(chain.Select(c => (System.Text.Json.Nodes.JsonNode?)c).ToArray()),
        }, ct);
        return new(request.policy.Required, chain);
    }
}
