using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Features;
using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Modules.Organisation;
using System.ComponentModel.DataAnnotations;

namespace Saleeb.Application.Modules.Organisation;

public sealed record OrgAdminAnnounceRequest(AnnounceRequest r) : IRequest<AnnounceResult>;
public sealed class OrgAdminAnnounceHandler(OrgAdminOperations ops) : IRequestHandler<OrgAdminAnnounceRequest, AnnounceResult>
{
    public Task<AnnounceResult> Handle(OrgAdminAnnounceRequest request, CancellationToken ct) => ops.Announce(request.r, ct);
}

public sealed record OrgAdminAuditRequest(Guid? familyId) : IRequest<List<OrgAuditDto>>;
public sealed class OrgAdminAuditHandler(OrgAdminOperations ops) : IRequestHandler<OrgAdminAuditRequest, List<OrgAuditDto>>
{
    public Task<List<OrgAuditDto>> Handle(OrgAdminAuditRequest request, CancellationToken ct) => ops.Audit(request.familyId, ct);
}

public sealed record OrgAdminPlacementRequest : IRequest<PlacementDto?>;
public sealed class OrgAdminPlacementHandler(OrgAdminOperations ops) : IRequestHandler<OrgAdminPlacementRequest, PlacementDto?>
{
    public Task<PlacementDto?> Handle(OrgAdminPlacementRequest request, CancellationToken ct) => ops.Placement(ct);
}

public sealed record OrgAdminSetSecretaryRequest(Guid familyId, Guid? userId) : IRequest<ApiResult>;
public sealed class OrgAdminSetSecretaryHandler(OrgAdminOperations ops) : IRequestHandler<OrgAdminSetSecretaryRequest, ApiResult>
{
    public Task<ApiResult> Handle(OrgAdminSetSecretaryRequest request, CancellationToken ct) => ops.SetSecretary(request.familyId, request.userId, ct);
}

public sealed record OrgFamiliesListFamiliesRequest(PageQuery p) : IRequest<PagedResult<FamilyDto>>;
public sealed class OrgFamiliesListFamiliesHandler(OrgFamiliesOperations ops) : IRequestHandler<OrgFamiliesListFamiliesRequest, PagedResult<FamilyDto>>
{
    public Task<PagedResult<FamilyDto>> Handle(OrgFamiliesListFamiliesRequest request, CancellationToken ct) => ops.ListFamilies(request.p, ct);
}

public sealed record OrgFamiliesGetFamilyRequest(Guid familyId) : IRequest<FamilyDto>;
public sealed class OrgFamiliesGetFamilyHandler(OrgFamiliesOperations ops) : IRequestHandler<OrgFamiliesGetFamilyRequest, FamilyDto>
{
    public Task<FamilyDto> Handle(OrgFamiliesGetFamilyRequest request, CancellationToken ct) => ops.GetFamily(request.familyId, ct);
}

public sealed record OrgFamiliesCreateFamilyRequest(FamilyWrite w) : IRequest<ApiResult>;
public sealed class OrgFamiliesCreateFamilyHandler(OrgFamiliesOperations ops) : IRequestHandler<OrgFamiliesCreateFamilyRequest, ApiResult>
{
    public Task<ApiResult> Handle(OrgFamiliesCreateFamilyRequest request, CancellationToken ct) => ops.CreateFamily(request.w, ct);
}

public sealed record OrgFamiliesUpdateFamilyRequest(Guid familyId, FamilyWrite w) : IRequest<FamilyDto>;
public sealed class OrgFamiliesUpdateFamilyHandler(OrgFamiliesOperations ops) : IRequestHandler<OrgFamiliesUpdateFamilyRequest, FamilyDto>
{
    public Task<FamilyDto> Handle(OrgFamiliesUpdateFamilyRequest request, CancellationToken ct) => ops.UpdateFamily(request.familyId, request.w, ct);
}

public sealed record OrgFamiliesDeleteFamilyRequest(Guid familyId) : IRequest<ApiResult>;
public sealed class OrgFamiliesDeleteFamilyHandler(OrgFamiliesOperations ops) : IRequestHandler<OrgFamiliesDeleteFamilyRequest, ApiResult>
{
    public Task<ApiResult> Handle(OrgFamiliesDeleteFamilyRequest request, CancellationToken ct) => ops.DeleteFamily(request.familyId, ct);
}

public sealed record OrgFamiliesAddFamilyMemberRequest(Guid familyId, FamilyMemberRequest r) : IRequest<ApiResult>;
public sealed class OrgFamiliesAddFamilyMemberHandler(OrgFamiliesOperations ops) : IRequestHandler<OrgFamiliesAddFamilyMemberRequest, ApiResult>
{
    public Task<ApiResult> Handle(OrgFamiliesAddFamilyMemberRequest request, CancellationToken ct) => ops.AddFamilyMember(request.familyId, request.r, ct);
}

public sealed record OrgFamiliesRemoveFamilyMemberRequest(Guid familyId, Guid userId) : IRequest<ApiResult>;
public sealed class OrgFamiliesRemoveFamilyMemberHandler(OrgFamiliesOperations ops) : IRequestHandler<OrgFamiliesRemoveFamilyMemberRequest, ApiResult>
{
    public Task<ApiResult> Handle(OrgFamiliesRemoveFamilyMemberRequest request, CancellationToken ct) => ops.RemoveFamilyMember(request.familyId, request.userId, ct);
}

public sealed record OrgFamiliesMoveFamilyMemberRequest(Guid familyId, Guid userId, MoveMemberRequest r) : IRequest<ApiResult>;
public sealed class OrgFamiliesMoveFamilyMemberHandler(OrgFamiliesOperations ops) : IRequestHandler<OrgFamiliesMoveFamilyMemberRequest, ApiResult>
{
    public Task<ApiResult> Handle(OrgFamiliesMoveFamilyMemberRequest request, CancellationToken ct) => ops.MoveFamilyMember(request.familyId, request.userId, request.r, ct);
}

public sealed record OrgMembershipMembersRequest(Guid familyId, Guid groupId, PageQuery p, string? role) : IRequest<PagedResult<MemberDto>>;
public sealed class OrgMembershipMembersHandler(OrgMembershipOperations ops) : IRequestHandler<OrgMembershipMembersRequest, PagedResult<MemberDto>>
{
    public Task<PagedResult<MemberDto>> Handle(OrgMembershipMembersRequest request, CancellationToken ct) => ops.Members(request.familyId, request.groupId, request.p, request.role, ct);
}

public sealed record OrgMembershipAssignRequest(Guid familyId, Guid groupId, AssignRequest r) : IRequest<ApiResult>;
public sealed class OrgMembershipAssignHandler(OrgMembershipOperations ops) : IRequestHandler<OrgMembershipAssignRequest, ApiResult>
{
    public Task<ApiResult> Handle(OrgMembershipAssignRequest request, CancellationToken ct) => ops.Assign(request.familyId, request.groupId, request.r, ct);
}

public sealed record OrgMembershipUnassignRequest(Guid familyId, Guid groupId, Guid userId, Guid? moveStudentsTo) : IRequest<ApiResult>;
public sealed class OrgMembershipUnassignHandler(OrgMembershipOperations ops) : IRequestHandler<OrgMembershipUnassignRequest, ApiResult>
{
    public Task<ApiResult> Handle(OrgMembershipUnassignRequest request, CancellationToken ct) => ops.Unassign(request.familyId, request.groupId, request.userId, request.moveStudentsTo, ct);
}

public sealed record OrgMembershipMoveServantRequest(Guid familyId, Guid fromGroupId, Guid servantId, MoveServantRequest r) : IRequest<ApiResult>;
public sealed class OrgMembershipMoveServantHandler(OrgMembershipOperations ops) : IRequestHandler<OrgMembershipMoveServantRequest, ApiResult>
{
    public Task<ApiResult> Handle(OrgMembershipMoveServantRequest request, CancellationToken ct) => ops.MoveServant(request.familyId, request.fromGroupId, request.servantId, request.r, ct);
}

public sealed record OrgMembershipAssignAssistantStageRequest(Guid familyId, Guid stageId, Guid assistantId) : IRequest<ApiResult>;
public sealed class OrgMembershipAssignAssistantStageHandler(OrgMembershipOperations ops) : IRequestHandler<OrgMembershipAssignAssistantStageRequest, ApiResult>
{
    public Task<ApiResult> Handle(OrgMembershipAssignAssistantStageRequest request, CancellationToken ct) => ops.AssignAssistantStage(request.familyId, request.stageId, request.assistantId, ct);
}

public sealed record OrgMembershipUnassignAssistantStageRequest(Guid familyId, Guid stageId, Guid assistantId) : IRequest<ApiResult>;
public sealed class OrgMembershipUnassignAssistantStageHandler(OrgMembershipOperations ops) : IRequestHandler<OrgMembershipUnassignAssistantStageRequest, ApiResult>
{
    public Task<ApiResult> Handle(OrgMembershipUnassignAssistantStageRequest request, CancellationToken ct) => ops.UnassignAssistantStage(request.familyId, request.stageId, request.assistantId, ct);
}

public sealed record OrgMembershipTreeRequest(Guid familyId) : IRequest<List<OrgTreeStage>>;
public sealed class OrgMembershipTreeHandler(OrgMembershipOperations ops) : IRequestHandler<OrgMembershipTreeRequest, List<OrgTreeStage>>
{
    public Task<List<OrgTreeStage>> Handle(OrgMembershipTreeRequest request, CancellationToken ct) => ops.Tree(request.familyId, ct);
}

public sealed record OrgStructureStagesRequest(Guid familyId) : IRequest<List<StageDto>>;
public sealed class OrgStructureStagesHandler(OrgStructureOperations ops) : IRequestHandler<OrgStructureStagesRequest, List<StageDto>>
{
    public Task<List<StageDto>> Handle(OrgStructureStagesRequest request, CancellationToken ct) => ops.Stages(request.familyId, ct);
}

public sealed record OrgStructureCreateStageRequest(Guid familyId, StageWrite w) : IRequest<ApiResult>;
public sealed class OrgStructureCreateStageHandler(OrgStructureOperations ops) : IRequestHandler<OrgStructureCreateStageRequest, ApiResult>
{
    public Task<ApiResult> Handle(OrgStructureCreateStageRequest request, CancellationToken ct) => ops.CreateStage(request.familyId, request.w, ct);
}

public sealed record OrgStructureUpdateStageRequest(Guid familyId, Guid stageId, StageWrite w) : IRequest<StageDto>;
public sealed class OrgStructureUpdateStageHandler(OrgStructureOperations ops) : IRequestHandler<OrgStructureUpdateStageRequest, StageDto>
{
    public Task<StageDto> Handle(OrgStructureUpdateStageRequest request, CancellationToken ct) => ops.UpdateStage(request.familyId, request.stageId, request.w, ct);
}

public sealed record OrgStructureDeleteStageRequest(Guid familyId, Guid stageId) : IRequest<ApiResult>;
public sealed class OrgStructureDeleteStageHandler(OrgStructureOperations ops) : IRequestHandler<OrgStructureDeleteStageRequest, ApiResult>
{
    public Task<ApiResult> Handle(OrgStructureDeleteStageRequest request, CancellationToken ct) => ops.DeleteStage(request.familyId, request.stageId, ct);
}

public sealed record OrgStructureGroupsRequest(Guid familyId, PageQuery p, Guid? stageId) : IRequest<PagedResult<GroupDto>>;
public sealed class OrgStructureGroupsHandler(OrgStructureOperations ops) : IRequestHandler<OrgStructureGroupsRequest, PagedResult<GroupDto>>
{
    public Task<PagedResult<GroupDto>> Handle(OrgStructureGroupsRequest request, CancellationToken ct) => ops.Groups(request.familyId, request.p, request.stageId, ct);
}

public sealed record OrgStructureCreateGroupRequest(Guid familyId, GroupWrite w) : IRequest<ApiResult>;
public sealed class OrgStructureCreateGroupHandler(OrgStructureOperations ops) : IRequestHandler<OrgStructureCreateGroupRequest, ApiResult>
{
    public Task<ApiResult> Handle(OrgStructureCreateGroupRequest request, CancellationToken ct) => ops.CreateGroup(request.familyId, request.w, ct);
}

public sealed record OrgStructureUpdateGroupRequest(Guid familyId, Guid groupId, GroupWrite w) : IRequest<GroupDto>;
public sealed class OrgStructureUpdateGroupHandler(OrgStructureOperations ops) : IRequestHandler<OrgStructureUpdateGroupRequest, GroupDto>
{
    public Task<GroupDto> Handle(OrgStructureUpdateGroupRequest request, CancellationToken ct) => ops.UpdateGroup(request.familyId, request.groupId, request.w, ct);
}

public sealed record OrgStructureDeleteGroupRequest(Guid familyId, Guid groupId) : IRequest<ApiResult>;
public sealed class OrgStructureDeleteGroupHandler(OrgStructureOperations ops) : IRequestHandler<OrgStructureDeleteGroupRequest, ApiResult>
{
    public Task<ApiResult> Handle(OrgStructureDeleteGroupRequest request, CancellationToken ct) => ops.DeleteGroup(request.familyId, request.groupId, ct);
}

public sealed record OrgStructureSetStageStatusRequest(Guid familyId, Guid stageId, string status) : IRequest<StageDto>;
public sealed class OrgStructureSetStageStatusHandler(OrgStructureOperations ops) : IRequestHandler<OrgStructureSetStageStatusRequest, StageDto>
{
    public Task<StageDto> Handle(OrgStructureSetStageStatusRequest request, CancellationToken ct) => ops.SetStageStatus(request.familyId, request.stageId, request.status, ct);
}

public sealed record OrgStructureSetGroupStatusRequest(Guid familyId, Guid groupId, string status) : IRequest<GroupDto>;
public sealed class OrgStructureSetGroupStatusHandler(OrgStructureOperations ops) : IRequestHandler<OrgStructureSetGroupStatusRequest, GroupDto>
{
    public Task<GroupDto> Handle(OrgStructureSetGroupStatusRequest request, CancellationToken ct) => ops.SetGroupStatus(request.familyId, request.groupId, request.status, ct);
}

public sealed record StudentsListRequest(PageQuery p, Guid? familyId, Guid? groupId) : IRequest<PagedResult<StudentRowDto>>;
public sealed class StudentsListHandler(StudentsOperations ops) : IRequestHandler<StudentsListRequest, PagedResult<StudentRowDto>>
{
    public Task<PagedResult<StudentRowDto>> Handle(StudentsListRequest request, CancellationToken ct) => ops.List(request.p, request.familyId, request.groupId, ct);
}

public sealed record StudentsGetRequest(Guid id) : IRequest<StudentDetailDto>;
public sealed class StudentsGetHandler(StudentsOperations ops) : IRequestHandler<StudentsGetRequest, StudentDetailDto>
{
    public Task<StudentDetailDto> Handle(StudentsGetRequest request, CancellationToken ct) => ops.Get(request.id, ct);
}
