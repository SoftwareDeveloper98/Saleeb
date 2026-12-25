using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Features;
using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Modules.Points.Contracts;
using System.ComponentModel.DataAnnotations;
using Saleeb.Application.Modules.Gamification;
using System.Text.Json;
using System.Text.Json.Nodes;

namespace Saleeb.Application.Modules.Gamification;

public sealed record GamificationCatalogCategoriesRequest(Guid familyId) : IRequest<List<CategoryDto>>;
public sealed class GamificationCatalogCategoriesHandler(GamificationCatalogOperations ops) : IRequestHandler<GamificationCatalogCategoriesRequest, List<CategoryDto>>
{
    public Task<List<CategoryDto>> Handle(GamificationCatalogCategoriesRequest request, CancellationToken ct) => ops.Categories(request.familyId, ct);
}

public sealed record GamificationCatalogCreateCategoryRequest(Guid familyId, CategoryWrite w) : IRequest<ApiResult>;
public sealed class GamificationCatalogCreateCategoryHandler(GamificationCatalogOperations ops) : IRequestHandler<GamificationCatalogCreateCategoryRequest, ApiResult>
{
    public Task<ApiResult> Handle(GamificationCatalogCreateCategoryRequest request, CancellationToken ct) => ops.CreateCategory(request.familyId, request.w, ct);
}

public sealed record GamificationCatalogDeleteCategoryRequest(Guid familyId, Guid id) : IRequest<ApiResult>;
public sealed class GamificationCatalogDeleteCategoryHandler(GamificationCatalogOperations ops) : IRequestHandler<GamificationCatalogDeleteCategoryRequest, ApiResult>
{
    public Task<ApiResult> Handle(GamificationCatalogDeleteCategoryRequest request, CancellationToken ct) => ops.DeleteCategory(request.familyId, request.id, ct);
}

public sealed record GamificationCatalogAchievementsRequest(Guid familyId) : IRequest<List<AchievementDto>>;
public sealed class GamificationCatalogAchievementsHandler(GamificationCatalogOperations ops) : IRequestHandler<GamificationCatalogAchievementsRequest, List<AchievementDto>>
{
    public Task<List<AchievementDto>> Handle(GamificationCatalogAchievementsRequest request, CancellationToken ct) => ops.Achievements(request.familyId, ct);
}

public sealed record GamificationCatalogCreateAchievementRequest(Guid familyId, AchievementWrite w) : IRequest<ApiResult>;
public sealed class GamificationCatalogCreateAchievementHandler(GamificationCatalogOperations ops) : IRequestHandler<GamificationCatalogCreateAchievementRequest, ApiResult>
{
    public Task<ApiResult> Handle(GamificationCatalogCreateAchievementRequest request, CancellationToken ct) => ops.CreateAchievement(request.familyId, request.w, ct);
}

public sealed record GamificationCatalogDeleteAchievementRequest(Guid familyId, Guid id) : IRequest<ApiResult>;
public sealed class GamificationCatalogDeleteAchievementHandler(GamificationCatalogOperations ops) : IRequestHandler<GamificationCatalogDeleteAchievementRequest, ApiResult>
{
    public Task<ApiResult> Handle(GamificationCatalogDeleteAchievementRequest request, CancellationToken ct) => ops.DeleteAchievement(request.familyId, request.id, ct);
}

public sealed record GamificationCatalogUpdateAchievementRequest(Guid familyId, Guid id, AchievementEdit w) : IRequest<AchievementDto>;
public sealed class GamificationCatalogUpdateAchievementHandler(GamificationCatalogOperations ops) : IRequestHandler<GamificationCatalogUpdateAchievementRequest, AchievementDto>
{
    public Task<AchievementDto> Handle(GamificationCatalogUpdateAchievementRequest request, CancellationToken ct) => ops.UpdateAchievement(request.familyId, request.id, request.w, ct);
}

public sealed record GamificationCatalogGrantAchievementRequest(Guid familyId, Guid id, Guid studentId) : IRequest<ApiResult>;
public sealed class GamificationCatalogGrantAchievementHandler(GamificationCatalogOperations ops) : IRequestHandler<GamificationCatalogGrantAchievementRequest, ApiResult>
{
    public Task<ApiResult> Handle(GamificationCatalogGrantAchievementRequest request, CancellationToken ct) => ops.GrantAchievement(request.familyId, request.id, request.studentId, ct);
}

public sealed record GamificationCatalogAchievementCountsRequest(Guid familyId) : IRequest<Dictionary<string, int>>;
public sealed class GamificationCatalogAchievementCountsHandler(GamificationCatalogOperations ops) : IRequestHandler<GamificationCatalogAchievementCountsRequest, Dictionary<string, int>>
{
    public Task<Dictionary<string, int>> Handle(GamificationCatalogAchievementCountsRequest request, CancellationToken ct) => ops.AchievementCounts(request.familyId, ct);
}

public sealed record GamificationChallengesChallengesRequest(Guid familyId, PageQuery p, string? status, Guid? groupId, Guid? competitionId) : IRequest<PagedResult<ChallengeDto>>;
public sealed class GamificationChallengesChallengesHandler(GamificationChallengesOperations ops) : IRequestHandler<GamificationChallengesChallengesRequest, PagedResult<ChallengeDto>>
{
    public Task<PagedResult<ChallengeDto>> Handle(GamificationChallengesChallengesRequest request, CancellationToken ct) => ops.Challenges(request.familyId, request.p, request.status, request.groupId, request.competitionId, ct);
}

public sealed record GamificationChallengesCreateChallengeRequest(Guid familyId, ChallengeWrite w) : IRequest<ApiResult>;
public sealed class GamificationChallengesCreateChallengeHandler(GamificationChallengesOperations ops) : IRequestHandler<GamificationChallengesCreateChallengeRequest, ApiResult>
{
    public Task<ApiResult> Handle(GamificationChallengesCreateChallengeRequest request, CancellationToken ct) => ops.CreateChallenge(request.familyId, request.w, ct);
}

public sealed record GamificationChallengesUpdateChallengeRequest(Guid familyId, Guid id, ChallengeWrite w) : IRequest<ChallengeDto>;
public sealed class GamificationChallengesUpdateChallengeHandler(GamificationChallengesOperations ops) : IRequestHandler<GamificationChallengesUpdateChallengeRequest, ChallengeDto>
{
    public Task<ChallengeDto> Handle(GamificationChallengesUpdateChallengeRequest request, CancellationToken ct) => ops.UpdateChallenge(request.familyId, request.id, request.w, ct);
}

public sealed record GamificationChallengesChallengeActionRequest(Guid familyId, Guid id, string op) : IRequest<ApiResult>;
public sealed class GamificationChallengesChallengeActionHandler(GamificationChallengesOperations ops) : IRequestHandler<GamificationChallengesChallengeActionRequest, ApiResult>
{
    public Task<ApiResult> Handle(GamificationChallengesChallengeActionRequest request, CancellationToken ct) => ops.ChallengeAction(request.familyId, request.id, request.op, ct);
}

public sealed record GamificationChallengesDeleteChallengeRequest(Guid familyId, Guid id) : IRequest<ApiResult>;
public sealed class GamificationChallengesDeleteChallengeHandler(GamificationChallengesOperations ops) : IRequestHandler<GamificationChallengesDeleteChallengeRequest, ApiResult>
{
    public Task<ApiResult> Handle(GamificationChallengesDeleteChallengeRequest request, CancellationToken ct) => ops.DeleteChallenge(request.familyId, request.id, ct);
}

public sealed record GamificationCompetitionsCompetitionsRequest(Guid familyId, PageQuery p, string? status, Guid? groupId) : IRequest<PagedResult<CompetitionDto>>;
public sealed class GamificationCompetitionsCompetitionsHandler(GamificationCompetitionsOperations ops) : IRequestHandler<GamificationCompetitionsCompetitionsRequest, PagedResult<CompetitionDto>>
{
    public Task<PagedResult<CompetitionDto>> Handle(GamificationCompetitionsCompetitionsRequest request, CancellationToken ct) => ops.Competitions(request.familyId, request.p, request.status, request.groupId, ct);
}

public sealed record GamificationCompetitionsCreateCompetitionRequest(Guid familyId, CompetitionWrite w) : IRequest<ApiResult>;
public sealed class GamificationCompetitionsCreateCompetitionHandler(GamificationCompetitionsOperations ops) : IRequestHandler<GamificationCompetitionsCreateCompetitionRequest, ApiResult>
{
    public Task<ApiResult> Handle(GamificationCompetitionsCreateCompetitionRequest request, CancellationToken ct) => ops.CreateCompetition(request.familyId, request.w, ct);
}

public sealed record GamificationCompetitionsUpdateCompetitionRequest(Guid familyId, Guid id, CompetitionWrite w) : IRequest<CompetitionDto>;
public sealed class GamificationCompetitionsUpdateCompetitionHandler(GamificationCompetitionsOperations ops) : IRequestHandler<GamificationCompetitionsUpdateCompetitionRequest, CompetitionDto>
{
    public Task<CompetitionDto> Handle(GamificationCompetitionsUpdateCompetitionRequest request, CancellationToken ct) => ops.UpdateCompetition(request.familyId, request.id, request.w, ct);
}

public sealed record GamificationCompetitionsCompetitionActionRequest(Guid familyId, Guid id, string op) : IRequest<CompetitionDto>;
public sealed class GamificationCompetitionsCompetitionActionHandler(GamificationCompetitionsOperations ops) : IRequestHandler<GamificationCompetitionsCompetitionActionRequest, CompetitionDto>
{
    public Task<CompetitionDto> Handle(GamificationCompetitionsCompetitionActionRequest request, CancellationToken ct) => ops.CompetitionAction(request.familyId, request.id, request.op, ct);
}

public sealed record GamificationCompetitionsDeleteCompetitionRequest(Guid familyId, Guid id) : IRequest<ApiResult>;
public sealed class GamificationCompetitionsDeleteCompetitionHandler(GamificationCompetitionsOperations ops) : IRequestHandler<GamificationCompetitionsDeleteCompetitionRequest, ApiResult>
{
    public Task<ApiResult> Handle(GamificationCompetitionsDeleteCompetitionRequest request, CancellationToken ct) => ops.DeleteCompetition(request.familyId, request.id, ct);
}

public sealed record GamificationCompetitionsCrossFamilyCompetitionsRequest(PageQuery p, string? status) : IRequest<PagedResult<CompetitionDto>>;
public sealed class GamificationCompetitionsCrossFamilyCompetitionsHandler(GamificationCompetitionsOperations ops) : IRequestHandler<GamificationCompetitionsCrossFamilyCompetitionsRequest, PagedResult<CompetitionDto>>
{
    public Task<PagedResult<CompetitionDto>> Handle(GamificationCompetitionsCrossFamilyCompetitionsRequest request, CancellationToken ct) => ops.CrossFamilyCompetitions(request.p, request.status, ct);
}

public sealed record GamificationCompetitionsCreateCrossFamilyCompetitionRequest(CompetitionWrite w) : IRequest<ApiResult>;
public sealed class GamificationCompetitionsCreateCrossFamilyCompetitionHandler(GamificationCompetitionsOperations ops) : IRequestHandler<GamificationCompetitionsCreateCrossFamilyCompetitionRequest, ApiResult>
{
    public Task<ApiResult> Handle(GamificationCompetitionsCreateCrossFamilyCompetitionRequest request, CancellationToken ct) => ops.CreateCrossFamilyCompetition(request.w, ct);
}

public sealed record GamificationCompetitionsUpdateCrossFamilyCompetitionRequest(Guid id, CompetitionWrite w) : IRequest<CompetitionDto>;
public sealed class GamificationCompetitionsUpdateCrossFamilyCompetitionHandler(GamificationCompetitionsOperations ops) : IRequestHandler<GamificationCompetitionsUpdateCrossFamilyCompetitionRequest, CompetitionDto>
{
    public Task<CompetitionDto> Handle(GamificationCompetitionsUpdateCrossFamilyCompetitionRequest request, CancellationToken ct) => ops.UpdateCrossFamilyCompetition(request.id, request.w, ct);
}

public sealed record GamificationCompetitionsCrossFamilyCompetitionActionRequest(Guid id, string op) : IRequest<CompetitionDto>;
public sealed class GamificationCompetitionsCrossFamilyCompetitionActionHandler(GamificationCompetitionsOperations ops) : IRequestHandler<GamificationCompetitionsCrossFamilyCompetitionActionRequest, CompetitionDto>
{
    public Task<CompetitionDto> Handle(GamificationCompetitionsCrossFamilyCompetitionActionRequest request, CancellationToken ct) => ops.CrossFamilyCompetitionAction(request.id, request.op, ct);
}

public sealed record GamificationCompetitionsDeleteCrossFamilyCompetitionRequest(Guid id) : IRequest<ApiResult>;
public sealed class GamificationCompetitionsDeleteCrossFamilyCompetitionHandler(GamificationCompetitionsOperations ops) : IRequestHandler<GamificationCompetitionsDeleteCrossFamilyCompetitionRequest, ApiResult>
{
    public Task<ApiResult> Handle(GamificationCompetitionsDeleteCrossFamilyCompetitionRequest request, CancellationToken ct) => ops.DeleteCrossFamilyCompetition(request.id, ct);
}

public sealed record GamificationExtrasJoinRequest(Guid familyId, Guid competitionId) : IRequest<ApiResult>;
public sealed class GamificationExtrasJoinHandler(GamificationExtrasOperations ops) : IRequestHandler<GamificationExtrasJoinRequest, ApiResult>
{
    public Task<ApiResult> Handle(GamificationExtrasJoinRequest request, CancellationToken ct) => ops.Join(request.familyId, request.competitionId, ct);
}

public sealed record GamificationExtrasCompetitionBoardRequest(Guid familyId, Guid competitionId, int limit) : IRequest<BoardDto>;
public sealed class GamificationExtrasCompetitionBoardHandler(GamificationExtrasOperations ops) : IRequestHandler<GamificationExtrasCompetitionBoardRequest, BoardDto>
{
    public Task<BoardDto> Handle(GamificationExtrasCompetitionBoardRequest request, CancellationToken ct) => ops.CompetitionBoard(request.familyId, request.competitionId, request.limit, ct);
}

public sealed record GamificationExtrasPublishResultsRequest(Guid familyId, Guid competitionId) : IRequest<PublishResultsDto>;
public sealed class GamificationExtrasPublishResultsHandler(GamificationExtrasOperations ops) : IRequestHandler<GamificationExtrasPublishResultsRequest, PublishResultsDto>
{
    public Task<PublishResultsDto> Handle(GamificationExtrasPublishResultsRequest request, CancellationToken ct) => ops.PublishResults(request.familyId, request.competitionId, ct);
}

public sealed record GamificationExtrasCancelSubmissionRequest(Guid familyId, Guid submissionId) : IRequest<ApiResult>;
public sealed class GamificationExtrasCancelSubmissionHandler(GamificationExtrasOperations ops) : IRequestHandler<GamificationExtrasCancelSubmissionRequest, ApiResult>
{
    public Task<ApiResult> Handle(GamificationExtrasCancelSubmissionRequest request, CancellationToken ct) => ops.CancelSubmission(request.familyId, request.submissionId, ct);
}

public sealed record GamificationExtrasGlobalBoardRequest(string period, int limit) : IRequest<BoardDto>;
public sealed class GamificationExtrasGlobalBoardHandler(GamificationExtrasOperations ops) : IRequestHandler<GamificationExtrasGlobalBoardRequest, BoardDto>
{
    public Task<BoardDto> Handle(GamificationExtrasGlobalBoardRequest request, CancellationToken ct) => ops.GlobalBoard(request.period, request.limit, ct);
}

public sealed record GamificationExtrasConfigRequest(Guid familyId) : IRequest<GamiConfigDto>;
public sealed class GamificationExtrasConfigHandler(GamificationExtrasOperations ops) : IRequestHandler<GamificationExtrasConfigRequest, GamiConfigDto>
{
    public Task<GamiConfigDto> Handle(GamificationExtrasConfigRequest request, CancellationToken ct) => ops.Config(request.familyId, ct);
}

public sealed record GamificationExtrasSaveConfigRequest(Guid familyId, GamiConfigDto w) : IRequest<GamiConfigDto>;
public sealed class GamificationExtrasSaveConfigHandler(GamificationExtrasOperations ops) : IRequestHandler<GamificationExtrasSaveConfigRequest, GamiConfigDto>
{
    public Task<GamiConfigDto> Handle(GamificationExtrasSaveConfigRequest request, CancellationToken ct) => ops.SaveConfig(request.familyId, request.w, ct);
}

public sealed record GamificationExtrasAchievementsOfRequest(Guid familyId, Guid studentId) : IRequest<List<EarnedAchievementDto>>;
public sealed class GamificationExtrasAchievementsOfHandler(GamificationExtrasOperations ops) : IRequestHandler<GamificationExtrasAchievementsOfRequest, List<EarnedAchievementDto>>
{
    public Task<List<EarnedAchievementDto>> Handle(GamificationExtrasAchievementsOfRequest request, CancellationToken ct) => ops.AchievementsOf(request.familyId, request.studentId, ct);
}

public sealed record GamificationExtrasAuditRequest(Guid familyId, PageQuery p) : IRequest<PagedResult<GamiAuditDto>>;
public sealed class GamificationExtrasAuditHandler(GamificationExtrasOperations ops) : IRequestHandler<GamificationExtrasAuditRequest, PagedResult<GamiAuditDto>>
{
    public Task<PagedResult<GamiAuditDto>> Handle(GamificationExtrasAuditRequest request, CancellationToken ct) => ops.Audit(request.familyId, request.p, ct);
}

public sealed record GamificationExtrasJoinCrossRequest(Guid competitionId) : IRequest<ApiResult>;
public sealed class GamificationExtrasJoinCrossHandler(GamificationExtrasOperations ops) : IRequestHandler<GamificationExtrasJoinCrossRequest, ApiResult>
{
    public Task<ApiResult> Handle(GamificationExtrasJoinCrossRequest request, CancellationToken ct) => ops.JoinCross(request.competitionId, ct);
}

public sealed record GamificationExtrasCrossBoardRequest(Guid competitionId, int limit) : IRequest<BoardDto>;
public sealed class GamificationExtrasCrossBoardHandler(GamificationExtrasOperations ops) : IRequestHandler<GamificationExtrasCrossBoardRequest, BoardDto>
{
    public Task<BoardDto> Handle(GamificationExtrasCrossBoardRequest request, CancellationToken ct) => ops.CrossBoard(request.competitionId, request.limit, ct);
}

public sealed record GamificationExtrasPublishCrossResultsRequest(Guid competitionId) : IRequest<PublishResultsDto>;
public sealed class GamificationExtrasPublishCrossResultsHandler(GamificationExtrasOperations ops) : IRequestHandler<GamificationExtrasPublishCrossResultsRequest, PublishResultsDto>
{
    public Task<PublishResultsDto> Handle(GamificationExtrasPublishCrossResultsRequest request, CancellationToken ct) => ops.PublishCrossResults(request.competitionId, ct);
}

public sealed record GamificationSubmissionsSubmitRequest(Guid familyId, Guid id, SubmitRequest r) : IRequest<ApiResult>;
public sealed class GamificationSubmissionsSubmitHandler(GamificationSubmissionsOperations ops) : IRequestHandler<GamificationSubmissionsSubmitRequest, ApiResult>
{
    public Task<ApiResult> Handle(GamificationSubmissionsSubmitRequest request, CancellationToken ct) => ops.Submit(request.familyId, request.id, request.r, ct);
}

public sealed record GamificationSubmissionsSubmissionsRequest(Guid familyId, PageQuery p, string? status, Guid? challengeId) : IRequest<PagedResult<SubmissionDto>>;
public sealed class GamificationSubmissionsSubmissionsHandler(GamificationSubmissionsOperations ops) : IRequestHandler<GamificationSubmissionsSubmissionsRequest, PagedResult<SubmissionDto>>
{
    public Task<PagedResult<SubmissionDto>> Handle(GamificationSubmissionsSubmissionsRequest request, CancellationToken ct) => ops.Submissions(request.familyId, request.p, request.status, request.challengeId, ct);
}

public sealed record GamificationSubmissionsReviewRequest(Guid familyId, Guid submissionId, ReviewRequest r) : IRequest<SubmissionDto>;
public sealed class GamificationSubmissionsReviewHandler(GamificationSubmissionsOperations ops) : IRequestHandler<GamificationSubmissionsReviewRequest, SubmissionDto>
{
    public Task<SubmissionDto> Handle(GamificationSubmissionsReviewRequest request, CancellationToken ct) => ops.Review(request.familyId, request.submissionId, request.r, ct);
}
