using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Identity.Contracts;
using Saleeb.Application.Modules.Identity.Permissions;
using System.ComponentModel.DataAnnotations;

namespace Saleeb.Api.Features;



/// <summary>Permission catalogue (223 `module.action` keys: 220 Flutter keys + 3 merged church_management keys), the caller's effective permissions, and delegation (per-user allow/deny).</summary>
[ApiController, Route("api/v1/permissions"), Authorize, Produces("application/json")]
public sealed class PermissionsController : ControllerBase
{
    private readonly IMessenger _messenger;
    public PermissionsController(IMessenger messenger) => _messenger = messenger;


    /// <summary>The complete catalogue.</summary>
    [HttpGet("catalog"), ProducesResponseType(typeof(List<PermissionDto>), 200)]
    public async Task<List<PermissionDto>> Catalog() => await _messenger.Send(new GetPermissionCatalogQuery());


    /// <summary>Permission keys the caller currently holds (optionally for one family). The UI may use it to hide controls; the server enforces regardless.</summary>
    [HttpGet("me"), ProducesResponseType(typeof(List<string>), 200)]
    public async Task<List<string>> Mine([FromQuery] Guid? familyId, CancellationToken ct) => await _messenger.Send(new GetMyPermissionsQuery(familyId), ct);


    /// <summary>Grants/denies currently set for a user (permissions.view; the target must be below the caller and in scope).</summary>
    [HttpGet("users/{userId:guid}"), ProducesResponseType(typeof(List<GrantDto>), 200)]
    public async Task<List<GrantDto>> UserGrants(Guid userId, CancellationToken ct) => await _messenger.Send(new GetUserGrantsQuery(userId), ct);


    /// <summary>
    /// Replaces the grants of a user for a family. Effect: allow | deny | inherit (removes the grant).
    /// Rules: a manager can only delegate permissions that are `delegatable`, that they hold themselves, that apply to the target's role, to people below their own role; `requiresApproval` keys are Admin-only; students never receive staff permissions.
    /// </summary>
    [HttpPut("users/{userId:guid}"), ProducesResponseType(typeof(List<GrantDto>), 200)]
    public async Task<List<GrantDto>> SetGrants(Guid userId, SetGrantsRequest r, CancellationToken ct) => await _messenger.Send(new SetUserGrantsCommand(userId, r), ct);


    /// <summary>The complete permission workspace (role grants, user grants, audit log, family policies and delegation templates). Any signed-in caller may read it; the server enforces it.</summary>
    [HttpGet("workspace"), ProducesResponseType(typeof(WorkspaceGrants), 200)]
    public async Task<WorkspaceGrants> GetWorkspace(CancellationToken ct) => await _messenger.Send(new GetPermissionWorkspaceQuery(), ct);


    /// <summary>
    /// Saves the permission workspace. Admins may change everything. Managers holding `permissions.manage` may only add/change user grants for people below them inside their scope and family templates for lower roles; role grants and policies are Admin-only.
    /// </summary>
    [HttpPut("workspace"), ProducesResponseType(typeof(WorkspaceGrants), 200)]
    public async Task<WorkspaceGrants> SaveWorkspace([FromBody] WorkspaceGrants workspace, CancellationToken ct) => await _messenger.Send(new SavePermissionWorkspaceCommand(workspace), ct);


    /// <summary>Admin only: clears all grants, policies and templates and records a reset audit entry. Default templates are seeded again on the next read.</summary>
    [HttpPost("workspace/reset"), ProducesResponseType(typeof(WorkspaceGrants), 200)]
    public async Task<WorkspaceGrants> ResetWorkspace(CancellationToken ct) => await _messenger.Send(new ResetPermissionWorkspaceCommand(), ct);


    /// <summary>Custom staff roles and the account-to-role assignments.</summary>
    [HttpGet("custom-roles"), ProducesResponseType(typeof(CustomRoleSet), 200)]
    public async Task<CustomRoleSet> GetCustomRoles(CancellationToken ct) => await _messenger.Send(new GetCustomRolesQuery(), ct);


    /// <summary>Admin only: replaces the custom role definitions and assignments.</summary>
    [HttpPut("custom-roles"), ProducesResponseType(typeof(CustomRoleSet), 200)]
    public async Task<CustomRoleSet> SaveCustomRoles([FromBody] CustomRoleSet roles, CancellationToken ct) => await _messenger.Send(new SaveCustomRolesCommand(roles), ct);


    /// <summary>Admin only: gives a staff account a custom role. Send `customRoleId: null` to return the account to its built-in role.</summary>
    [HttpPut("users/{userId:guid}/custom-role"), ProducesResponseType(typeof(CustomRoleSet), 200)]
    public async Task<CustomRoleSet> AssignCustomRole(Guid userId, [FromBody] AssignCustomRoleRequest r, CancellationToken ct) => await _messenger.Send(new AssignCustomRoleCommand(userId, r), ct);
}
