using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Saleeb.Application.Common;
using Saleeb.Application.Features;
using System.ComponentModel.DataAnnotations;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Organisation;

namespace Saleeb.Api.Features;



/// <summary>Families, stages, groups and who serves/studies where (the family → stage → group hierarchy).</summary>
[ApiController, Route("api/v1"), Authorize, Produces("application/json")]
public sealed class OrgController : ControllerBase
{
    private readonly IMessenger _m;

    public OrgController(IMessenger m) => _m = m;


    // ------------------------------------------------------------------ families
    /// <summary>Families visible to the caller (admin: all; others: the families they belong to). Paginated, searchable by name, sortable by name|createdAt.</summary>
    [HttpGet("families"), ProducesResponseType(typeof(PagedResult<FamilyDto>), 200)]
    public async Task<PagedResult<FamilyDto>> ListFamilies([FromQuery] PageQuery p, CancellationToken ct) => await _m.Send(new OrgFamiliesListFamiliesRequest(p), ct);


    /// <summary>One family with live statistics (members by role, groups, points, attendance rate).</summary>
    [HttpGet("families/{familyId:guid}"), ProducesResponseType(typeof(FamilyDto), 200)]
    public async Task<FamilyDto> GetFamily(Guid familyId, CancellationToken ct) => await _m.Send(new OrgFamiliesGetFamilyRequest(familyId), ct);


    /// <summary>Creates a family (permission families.create).</summary>
    [HttpPost("families"), ProducesResponseType(typeof(FamilyDto), 201)]
    public async Task<IActionResult> CreateFamily(FamilyWrite w, CancellationToken ct) => (await _m.Send(new OrgFamiliesCreateFamilyRequest(w), ct)).ToActionResult();


    /// <summary>Updates a family (permission families.edit, inside the caller's families).</summary>
    [HttpPut("families/{familyId:guid}"), ProducesResponseType(typeof(FamilyDto), 200)]
    public async Task<FamilyDto> UpdateFamily(Guid familyId, FamilyWrite w, CancellationToken ct) => await _m.Send(new OrgFamiliesUpdateFamilyRequest(familyId, w), ct);


    /// <summary>Soft-deletes a family. Rejected with 409 while it still has stages or members.</summary>
    [HttpDelete("families/{familyId:guid}")]
    public async Task<IActionResult> DeleteFamily(Guid familyId, CancellationToken ct) => (await _m.Send(new OrgFamiliesDeleteFamilyRequest(familyId), ct)).ToActionResult();


    /// <summary>Adds an existing user to a family with a family role (permission families.manage_members).</summary>
    [HttpPost("families/{familyId:guid}/members")]
    public async Task<IActionResult> AddFamilyMember(Guid familyId, FamilyMemberRequest r, CancellationToken ct) => (await _m.Send(new OrgFamiliesAddFamilyMemberRequest(familyId, r), ct)).ToActionResult();

    /// <summary>Removes a user from a family and ends their group assignments in it (permission families.manage_members).</summary>
    [HttpDelete("families/{familyId:guid}/members/{userId:guid}")]
    public async Task<IActionResult> RemoveMember(Guid familyId, Guid userId, CancellationToken ct) => (await _m.Send(new OrgFamiliesRemoveFamilyMemberRequest(familyId, userId), ct)).ToActionResult();

    /// <summary>Moves a user to another family (both need families.manage_members); their group assignments in the old family end.</summary>
    [HttpPost("families/{familyId:guid}/members/{userId:guid}/move")]
    public async Task<IActionResult> MoveMember(Guid familyId, Guid userId, MoveMemberRequest r, CancellationToken ct) => (await _m.Send(new OrgFamiliesMoveFamilyMemberRequest(familyId, userId, r), ct)).ToActionResult();


    // ------------------------------------------------------------------ stages
    /// <summary>Stages of a family ordered by `order`.</summary>
    [HttpGet("families/{familyId:guid}/stages"), ProducesResponseType(typeof(List<StageDto>), 200)]
    public async Task<List<StageDto>> Stages(Guid familyId, CancellationToken ct) => await _m.Send(new OrgStructureStagesRequest(familyId), ct);


    /// <summary>Creates a stage (permission org.manage_stages).</summary>
    [HttpPost("families/{familyId:guid}/stages"), ProducesResponseType(typeof(StageDto), 201)]
    public async Task<IActionResult> CreateStage(Guid familyId, StageWrite w, CancellationToken ct) => (await _m.Send(new OrgStructureCreateStageRequest(familyId, w), ct)).ToActionResult();


    /// <summary>Renames/reorders a stage.</summary>
    [HttpPut("families/{familyId:guid}/stages/{stageId:guid}"), ProducesResponseType(typeof(StageDto), 200)]
    public async Task<StageDto> UpdateStage(Guid familyId, Guid stageId, StageWrite w, CancellationToken ct) => await _m.Send(new OrgStructureUpdateStageRequest(familyId, stageId, w), ct);


    /// <summary>Soft-deletes a stage; 409 if it still has groups.</summary>
    [HttpDelete("families/{familyId:guid}/stages/{stageId:guid}")]
    public async Task<IActionResult> DeleteStage(Guid familyId, Guid stageId, CancellationToken ct) => (await _m.Send(new OrgStructureDeleteStageRequest(familyId, stageId), ct)).ToActionResult();


    // ------------------------------------------------------------------ groups
    /// <summary>Groups of a family the caller may see (servants/assistants: their own groups; secretary/admin: all). Optional stageId filter, paginated.</summary>
    [HttpGet("families/{familyId:guid}/groups"), ProducesResponseType(typeof(PagedResult<GroupDto>), 200)]
    public async Task<PagedResult<GroupDto>> Groups(Guid familyId, [FromQuery] PageQuery p, [FromQuery] Guid? stageId, CancellationToken ct) => await _m.Send(new OrgStructureGroupsRequest(familyId, p, stageId), ct);


    /// <summary>Creates a group inside a stage (permission org.manage_groups).</summary>
    [HttpPost("families/{familyId:guid}/groups"), ProducesResponseType(typeof(GroupDto), 201)]
    public async Task<IActionResult> CreateGroup(Guid familyId, GroupWrite w, CancellationToken ct) => (await _m.Send(new OrgStructureCreateGroupRequest(familyId, w), ct)).ToActionResult();


    /// <summary>Updates a group (name/order/stage).</summary>
    [HttpPut("families/{familyId:guid}/groups/{groupId:guid}"), ProducesResponseType(typeof(GroupDto), 200)]
    public async Task<GroupDto> UpdateGroup(Guid familyId, Guid groupId, GroupWrite w, CancellationToken ct) => await _m.Send(new OrgStructureUpdateGroupRequest(familyId, groupId, w), ct);


    /// <summary>Soft-deletes a group; 409 while it has active students.</summary>
    [HttpDelete("families/{familyId:guid}/groups/{groupId:guid}")]
    public async Task<IActionResult> DeleteGroup(Guid familyId, Guid groupId, CancellationToken ct) => (await _m.Send(new OrgStructureDeleteGroupRequest(familyId, groupId), ct)).ToActionResult();


    // ------------------------------------------------------------------ assignments
    /// <summary>Members (students, servants, assistants) of a group in the caller's scope. Paginated.</summary>
    [HttpGet("families/{familyId:guid}/groups/{groupId:guid}/members"), ProducesResponseType(typeof(PagedResult<MemberDto>), 200)]
    public async Task<PagedResult<MemberDto>> Members(Guid familyId, Guid groupId, [FromQuery] PageQuery p, [FromQuery] string? role, CancellationToken ct) => await _m.Send(new OrgMembershipMembersRequest(familyId, groupId, p, role), ct);


    /// <summary>Places a user in a group. A student can be in one group at a time (the previous placement is closed). Permission org.assign_students / assign_servants / assign_assistants.</summary>
    [HttpPost("families/{familyId:guid}/groups/{groupId:guid}/members")]
    public async Task<IActionResult> Assign(Guid familyId, Guid groupId, AssignRequest r, CancellationToken ct) => (await _m.Send(new OrgMembershipAssignRequest(familyId, groupId, r), ct)).ToActionResult();


    /// <summary>Ends a user's placement in a group.</summary>
    [HttpDelete("families/{familyId:guid}/groups/{groupId:guid}/members/{userId:guid}")]
    public async Task<IActionResult> Unassign(Guid familyId, Guid groupId, Guid userId, [FromQuery] Guid? moveStudentsTo, CancellationToken ct) => (await _m.Send(new OrgMembershipUnassignRequest(familyId, groupId, userId, moveStudentsTo), ct)).ToActionResult();


    /// <summary>Assigns an assistant secretary to an academic year. Multiple assistants may cover the same year.</summary>
    [HttpPost("families/{familyId:guid}/stages/{stageId:guid}/assistants/{assistantId:guid}")]
    public async Task<IActionResult> AssignAssistantStage(Guid familyId, Guid stageId, Guid assistantId, CancellationToken ct) => (await _m.Send(new OrgMembershipAssignAssistantStageRequest(familyId, stageId, assistantId), ct)).ToActionResult();

    /// <summary>Ends an assistant secretary's academic-year assignment.</summary>
    [HttpDelete("families/{familyId:guid}/stages/{stageId:guid}/assistants/{assistantId:guid}")]
    public async Task<IActionResult> UnassignAssistantStage(Guid familyId, Guid stageId, Guid assistantId, CancellationToken ct) => (await _m.Send(new OrgMembershipUnassignAssistantStageRequest(familyId, stageId, assistantId), ct)).ToActionResult();

    /// <summary>Whole organisation tree of a family (stages → groups with counts) for the dashboard.</summary>
    [HttpGet("families/{familyId:guid}/org/tree"), ProducesResponseType(typeof(List<OrgTreeStage>), 200)]
    public async Task<List<OrgTreeStage>> Tree(Guid familyId, CancellationToken ct) => await _m.Send(new OrgMembershipTreeRequest(familyId), ct);


    /// <summary>Sets a stage active, inactive or archived (org.manage_stages). New groups need an active stage.</summary>
    [HttpPost("families/{familyId:guid}/stages/{stageId:guid}/status"), ProducesResponseType(typeof(StageDto), 200)]
    public async Task<StageDto> StageStatus(Guid familyId, Guid stageId, OrgStatusWrite w, CancellationToken ct) => await _m.Send(new OrgStructureSetStageStatusRequest(familyId, stageId, w.Status), ct);

    /// <summary>Sets a group active, inactive or archived (org.manage_groups). Nobody can be placed in a group that is not active.</summary>
    [HttpPost("families/{familyId:guid}/groups/{groupId:guid}/status"), ProducesResponseType(typeof(GroupDto), 200)]
    public async Task<GroupDto> GroupStatus(Guid familyId, Guid groupId, OrgStatusWrite w, CancellationToken ct) => await _m.Send(new OrgStructureSetGroupStatusRequest(familyId, groupId, w.Status), ct);

    /// <summary>Moves a servant to another group, optionally with the students linked to him.</summary>
    [HttpPost("families/{familyId:guid}/groups/{groupId:guid}/members/{userId:guid}/move")]
    public async Task<IActionResult> MoveServant(Guid familyId, Guid groupId, Guid userId, MoveServantRequest r, CancellationToken ct) => (await _m.Send(new OrgMembershipMoveServantRequest(familyId, groupId, userId, r), ct)).ToActionResult();

    /// <summary>Announcement to an audience: all | family:{id} | stage:{id} | group:{id}. Returns how many people were notified.</summary>
    [HttpPost("org/announce"), ProducesResponseType(typeof(AnnounceResult), 200)]
    public async Task<AnnounceResult> Announce(AnnounceRequest r, CancellationToken ct) => await _m.Send(new OrgAdminAnnounceRequest(r), ct);

    /// <summary>Organisation audit trail (org.view_audit); without familyId it is the whole system and admin only.</summary>
    [HttpGet("org/audit"), ProducesResponseType(typeof(List<OrgAuditDto>), 200)]
    public async Task<List<OrgAuditDto>> OrgAudit([FromQuery] Guid? familyId, CancellationToken ct) => await _m.Send(new OrgAdminAuditRequest(familyId), ct);

    /// <summary>The caller's own place in the hierarchy (family, stage, group, servant, assistants); 204 when not placed.</summary>
    [HttpGet("org/me/placement"), ProducesResponseType(typeof(PlacementDto), 200)]
    public async Task<IActionResult> Placement(CancellationToken ct) { var p = await _m.Send(new OrgAdminPlacementRequest(), ct); return p == null ? NoContent() : Ok(p); }

    /// <summary>Replaces the family secretary, or clears it with a null userId (org.change_secretary).</summary>
    [HttpPut("families/{familyId:guid}/secretary")]
    public async Task<IActionResult> Secretary(Guid familyId, SecretaryWrite w, CancellationToken ct) => (await _m.Send(new OrgAdminSetSecretaryRequest(familyId, w.UserId), ct)).ToActionResult();
}
