using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Saleeb.Api.Common;
using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Features;
using Saleeb.Application.Modules.Points;
using Saleeb.Application.Modules.Points.Contracts;
using System.ComponentModel.DataAnnotations;
using Saleeb.Application.Modules.Gamification;

namespace Saleeb.Api.Features;



/// <summary>Competitions (family or group scope — never cross-family), challenges with review workflow, points ledger, achievements, leaderboards.</summary>
[ApiController, Route("api/v1/families/{familyId:guid}/gamification"), Authorize, Produces("application/json")]
public sealed class GamificationController : ControllerBase
{
    private readonly IMessenger _m;

    public GamificationController(IMessenger m) => _m = m;


    // ------------------------------------------------------------------ categories
    /// <summary>Challenge categories of the family.</summary>
    [HttpGet("categories"), ProducesResponseType(typeof(List<CategoryDto>), 200)]
    public async Task<List<CategoryDto>> Categories(Guid familyId, CancellationToken ct) => await _m.Send(new GamificationCatalogCategoriesRequest(familyId), ct);


    /// <summary>Creates a category (gamification.settings_manage).</summary>
    [HttpPost("categories"), ProducesResponseType(typeof(CategoryDto), 201)]
    public async Task<IActionResult> CreateCategory(Guid familyId, CategoryWrite w, CancellationToken ct) => (await _m.Send(new GamificationCatalogCreateCategoryRequest(familyId, w), ct)).ToActionResult();


    /// <summary>Deletes a category (soft). Challenges keep their reference.</summary>
    [HttpDelete("categories/{id:guid}")]
    public async Task<IActionResult> DeleteCategory(Guid familyId, Guid id, CancellationToken ct) => (await _m.Send(new GamificationCatalogDeleteCategoryRequest(familyId, id), ct)).ToActionResult();


    // ------------------------------------------------------------------ competitions
    /// <summary>Competitions. Students see active ones of their family or their group; staff see those in their scope. Filters: status, groupId. Sort: startsAt|title|createdAt.</summary>
    [HttpGet("competitions"), ProducesResponseType(typeof(PagedResult<CompetitionDto>), 200)]
    public async Task<PagedResult<CompetitionDto>> Competitions(Guid familyId, [FromQuery] PageQuery p, [FromQuery] string? status, [FromQuery] Guid? groupId, CancellationToken ct) => await _m.Send(new GamificationCompetitionsCompetitionsRequest(familyId, p, status, groupId), ct);


    /// <summary>Creates a draft competition. Scope `family` needs gamification.competitions_manage_scope (secretary/admin); scope `group` needs a group the caller serves; scope `crossFamily` needs gamification.cross_family_manage (admin) and at least two familyIds.</summary>
    [HttpPost("competitions"), ProducesResponseType(typeof(CompetitionDto), 201)]
    public async Task<IActionResult> CreateCompetition(Guid familyId, CompetitionWrite w, CancellationToken ct) => (await _m.Send(new GamificationCompetitionsCreateCompetitionRequest(familyId, w), ct)).ToActionResult();


    /// <summary>Edits a competition (gamification.competitions_edit).</summary>
    [HttpPut("competitions/{id:guid}"), ProducesResponseType(typeof(CompetitionDto), 200)]
    public async Task<CompetitionDto> UpdateCompetition(Guid familyId, Guid id, CompetitionWrite w, CancellationToken ct) => await _m.Send(new GamificationCompetitionsUpdateCompetitionRequest(familyId, id, w), ct);


    /// <summary>Publishes (draft → active) or ends/cancels a competition. op = publish | end | cancel.</summary>
    [HttpPost("competitions/{id:guid}/{op:regex(^(publish|end|cancel|pause|resume|archive|draft)$)}"), ProducesResponseType(typeof(CompetitionDto), 200)]
    public async Task<CompetitionDto> CompetitionAction(Guid familyId, Guid id, string op, CancellationToken ct) => await _m.Send(new GamificationCompetitionsCompetitionActionRequest(familyId, id, op), ct);


    /// <summary>Soft-deletes a competition (gamification.competitions_delete).</summary>
    [HttpDelete("competitions/{id:guid}")]
    public async Task<IActionResult> DeleteCompetition(Guid familyId, Guid id, CancellationToken ct) => (await _m.Send(new GamificationCompetitionsDeleteCompetitionRequest(familyId, id), ct)).ToActionResult();


    // ------------------------------------------------------------------ challenges
    /// <summary>Challenges. Students: active ones for their group/family with their own submission status. Staff: by scope. Filters: status, groupId, competitionId.</summary>
    [StudentAbility("self.view_challenges")]
    [HttpGet("challenges"), ProducesResponseType(typeof(PagedResult<ChallengeDto>), 200)]
    public async Task<PagedResult<ChallengeDto>> Challenges(Guid familyId, [FromQuery] PageQuery p, [FromQuery] string? status, [FromQuery] Guid? groupId, [FromQuery] Guid? competitionId, CancellationToken ct) => await _m.Send(new GamificationChallengesChallengesRequest(familyId, p, status, groupId, competitionId), ct);


    /// <summary>Creates a draft challenge (gamification.challenges_create). A group challenge needs a group in the caller's scope.</summary>
    [HttpPost("challenges"), ProducesResponseType(typeof(ChallengeDto), 201)]
    public async Task<IActionResult> CreateChallenge(Guid familyId, ChallengeWrite w, CancellationToken ct) => (await _m.Send(new GamificationChallengesCreateChallengeRequest(familyId, w), ct)).ToActionResult();


    /// <summary>Edits a challenge (gamification.challenges_edit).</summary>
    [HttpPut("challenges/{id:guid}"), ProducesResponseType(typeof(ChallengeDto), 200)]
    public async Task<ChallengeDto> UpdateChallenge(Guid familyId, Guid id, ChallengeWrite w, CancellationToken ct) => await _m.Send(new GamificationChallengesUpdateChallengeRequest(familyId, id, w), ct);


    /// <summary>Publishes (draft → active) or cancels a challenge.</summary>
    [HttpPost("challenges/{id:guid}/{op:regex(^(publish|end|cancel|pause|resume|archive|draft)$)}")]
    public async Task<IActionResult> ChallengeAction(Guid familyId, Guid id, string op, CancellationToken ct) => (await _m.Send(new GamificationChallengesChallengeActionRequest(familyId, id, op), ct)).ToActionResult();


    /// <summary>Soft-deletes a challenge (gamification.challenges_delete).</summary>
    [HttpDelete("challenges/{id:guid}")]
    public async Task<IActionResult> DeleteChallenge(Guid familyId, Guid id, CancellationToken ct) => (await _m.Send(new GamificationChallengesDeleteChallengeRequest(familyId, id), ct)).ToActionResult();


    // ------------------------------------------------------------------ submissions
    /// <summary>A student submits evidence for an active challenge of their family/group (self.submit_evidence). One live submission per student; auto-approved (points awarded) when the challenge needs no review.</summary>
    [StudentAbility("self.submit_evidence")]
    [HttpPost("challenges/{id:guid}/submissions"), ProducesResponseType(typeof(SubmissionDto), 201)]
    public async Task<IActionResult> Submit(Guid familyId, Guid id, SubmitRequest r, CancellationToken ct) => (await _m.Send(new GamificationSubmissionsSubmitRequest(familyId, id, r), ct)).ToActionResult();


    /// <summary>Submissions to review: staff see those of students in their scope (secretary: whole family; servant/assistant: assigned students); students see their own. Filters: status, challengeId.</summary>
    [HttpGet("submissions"), ProducesResponseType(typeof(PagedResult<SubmissionDto>), 200)]
    public async Task<PagedResult<SubmissionDto>> Submissions(Guid familyId, [FromQuery] PageQuery p, [FromQuery] string? status, [FromQuery] Guid? challengeId, CancellationToken ct) => await _m.Send(new GamificationSubmissionsSubmissionsRequest(familyId, p, status, challengeId), ct);


    /// <summary>Approves or rejects a pending submission. Approval awards the challenge points exactly once. The reviewer must be allowed to act on that student (scope).</summary>
    [HttpPost("submissions/{submissionId:guid}/review"), ProducesResponseType(typeof(SubmissionDto), 200)]
    public async Task<SubmissionDto> Review(Guid familyId, Guid submissionId, ReviewRequest r, CancellationToken ct) => await _m.Send(new GamificationSubmissionsReviewRequest(familyId, submissionId, r), ct);


    // ------------------------------------------------------------------ points
    /// <summary>Awards (positive, gamification.points_distribute) or adjusts (negative, gamification.points_adjust) points for a student in the caller's scope.</summary>
    [HttpPost("points"), ProducesResponseType(typeof(LedgerDto), 201)]
    public async Task<IActionResult> Award(Guid familyId, AwardRequest r, CancellationToken ct) => (await _m.Send(new AwardPointsCommand(familyId, r), ct)).ToActionResult();


    /// <summary>Points ledger. Students: their own; staff: students in scope (optional studentId filter; permission points_view). Newest first.</summary>
    [HttpPost("points/{txId:guid}/reverse"), ProducesResponseType(typeof(LedgerDto), 200)]
    public async Task<LedgerDto> ReversePoints(Guid familyId, Guid txId, ReverseRequest r, CancellationToken ct) => await _m.Send(new ReversePointsCommand(familyId, txId, r), ct);

    [HttpGet("points"), ProducesResponseType(typeof(PagedResult<LedgerDto>), 200)]
    public async Task<PagedResult<LedgerDto>> Ledger(Guid familyId, [FromQuery] PageQuery p, [FromQuery] Guid? studentId, CancellationToken ct) => await _m.Send(new GetPointsLedgerQuery(familyId, p, studentId), ct);


    // ------------------------------------------------------------------ leaderboard
    /// <summary>Leaderboard (top N, default 20, max 100) for a period (week|month|all). With groupId it ranks that group's students, otherwise the whole family. Ties share the same rank. Students may view family/group boards of their own family/group.</summary>
    [StudentAbility("self.view_leaderboards")]
    [HttpGet("leaderboard"), ProducesResponseType(typeof(BoardDto), 200)]
    public async Task<BoardDto> Leaderboard(Guid familyId, [FromQuery] string period = "month", [FromQuery] Guid? groupId = null, [FromQuery] int limit = 20, CancellationToken ct = default) => await _m.Send(new GetLeaderboardQuery(familyId, period, groupId, limit), ct);


    // ------------------------------------------------------------------ achievements
    /// <summary>Achievements of the family; for students `earned` reflects their own.</summary>
    [StudentAbility("self.view_achievements")]
    [HttpGet("achievements"), ProducesResponseType(typeof(List<AchievementDto>), 200)]
    public async Task<List<AchievementDto>> Achievements(Guid familyId, CancellationToken ct) => await _m.Send(new GamificationCatalogAchievementsRequest(familyId), ct);


    /// <summary>Creates an achievement definition (gamification.achievements_manage). It is granted automatically when a student's total earned points reach the threshold.</summary>
    [HttpPost("achievements"), ProducesResponseType(typeof(AchievementDto), 201)]
    public async Task<IActionResult> CreateAchievement(Guid familyId, AchievementWrite w, CancellationToken ct) => (await _m.Send(new GamificationCatalogCreateAchievementRequest(familyId, w), ct)).ToActionResult();


    /// <summary>Edits an achievement definition (gamification.achievements_manage).</summary>
    [HttpPut("achievements/{id:guid}"), ProducesResponseType(typeof(AchievementDto), 200)]
    public async Task<AchievementDto> UpdateAchievement(Guid familyId, Guid id, AchievementEdit w, CancellationToken ct) => await _m.Send(new GamificationCatalogUpdateAchievementRequest(familyId, id, w), ct);

    /// <summary>Grants an achievement to a student by hand (once per student).</summary>
    [HttpPost("achievements/{id:guid}/grant/{studentId:guid}")]
    public async Task<IActionResult> GrantAchievement(Guid familyId, Guid id, Guid studentId, CancellationToken ct) => (await _m.Send(new GamificationCatalogGrantAchievementRequest(familyId, id, studentId), ct)).ToActionResult();

    /// <summary>How many students in the caller's scope earned each achievement.</summary>
    [HttpGet("achievements/counts")]
    public async Task<Dictionary<string, int>> AchievementCounts(Guid familyId, CancellationToken ct) => await _m.Send(new GamificationCatalogAchievementCountsRequest(familyId), ct);

    /// <summary>Deletes an achievement definition (soft).</summary>
    [HttpDelete("achievements/{id:guid}")]
    public async Task<IActionResult> DeleteAchievement(Guid familyId, Guid id, CancellationToken ct) => (await _m.Send(new GamificationCatalogDeleteAchievementRequest(familyId, id), ct)).ToActionResult();


    /// <summary>Student dashboard data: week/month/total points, family and group rank, recent achievements, number of open challenges.</summary>
    [HttpGet("me/overview"), ProducesResponseType(typeof(OverviewDto), 200)]
    public async Task<OverviewDto> Overview(Guid familyId, CancellationToken ct) => await _m.Send(new GetPointsOverviewQuery(familyId), ct);


    // ------------------------------------------------------------------ stats
    /// <summary>Gamification statistics for the caller's scope (formulas: see docs). Permission gamification.analytics_view.</summary>
    [HttpGet("stats"), ProducesResponseType(typeof(GamiStatsDto), 200)]
    public async Task<GamiStatsDto> Stats(Guid familyId, CancellationToken ct) => await _m.Send(new GetGamificationStatsQuery(familyId), ct);

    // ------------------------------------------------------------------ extras
    /// <summary>A student joins an open competition of their group/family.</summary>
    [StudentAbility("self.join_challenges")]
    [HttpPost("competitions/{id:guid}/join")]
    public async Task<IActionResult> Join(Guid familyId, Guid id, CancellationToken ct) => (await _m.Send(new GamificationExtrasJoinRequest(familyId, id), ct)).ToActionResult();

    /// <summary>Competition board: approved points of the challenges linked to the competition.</summary>
    [StudentAbility("self.view_leaderboards")]
    [HttpGet("competitions/{id:guid}/board"), ProducesResponseType(typeof(BoardDto), 200)]
    public async Task<BoardDto> CompetitionBoard(Guid familyId, Guid id, [FromQuery] int limit = 20, CancellationToken ct = default) => await _m.Send(new GamificationExtrasCompetitionBoardRequest(familyId, id, limit), ct);

    /// <summary>Awards the prize points of an ended competition to its top students, once.</summary>
    [HttpPost("competitions/{id:guid}/publish-results"), ProducesResponseType(typeof(PublishResultsDto), 200)]
    public async Task<PublishResultsDto> PublishResults(Guid familyId, Guid id, CancellationToken ct) => await _m.Send(new GamificationExtrasPublishResultsRequest(familyId, id), ct);

    /// <summary>A student cancels their own pending submission.</summary>
    [HttpPost("submissions/{submissionId:guid}/cancel")]
    public async Task<IActionResult> CancelSubmission(Guid familyId, Guid submissionId, CancellationToken ct) => (await _m.Send(new GamificationExtrasCancelSubmissionRequest(familyId, submissionId), ct)).ToActionResult();

    /// <summary>Family gamification settings.</summary>
    [HttpGet("config"), ProducesResponseType(typeof(GamiConfigDto), 200)]
    public async Task<GamiConfigDto> Config(Guid familyId, CancellationToken ct) => await _m.Send(new GamificationExtrasConfigRequest(familyId), ct);

    [HttpPut("config"), ProducesResponseType(typeof(GamiConfigDto), 200)]
    public async Task<GamiConfigDto> SaveConfig(Guid familyId, GamiConfigDto w, CancellationToken ct) => await _m.Send(new GamificationExtrasSaveConfigRequest(familyId, w), ct);

    /// <summary>Achievements a student earned (staff in scope, or the student themself).</summary>
    [StudentAbility("self.view_achievements")]
    [HttpGet("students/{studentId:guid}/achievements"), ProducesResponseType(typeof(List<EarnedAchievementDto>), 200)]
    public async Task<List<EarnedAchievementDto>> AchievementsOf(Guid familyId, Guid studentId, CancellationToken ct) => await _m.Send(new GamificationExtrasAchievementsOfRequest(familyId, studentId), ct);

    /// <summary>Gamification audit trail of the family (newest first).</summary>
    [HttpGet("audit"), ProducesResponseType(typeof(PagedResult<GamiAuditDto>), 200)]
    public async Task<PagedResult<GamiAuditDto>> Audit(Guid familyId, [FromQuery] PageQuery p, CancellationToken ct) => await _m.Send(new GamificationExtrasAuditRequest(familyId, p), ct);
}

/// <summary>Cross-family gamification (global board admin; competitions with cross_family_manage).</summary>
[ApiController, Route("api/v1/gamification"), Authorize]
public sealed class GamificationGlobalController : ControllerBase
{
    private readonly IMessenger _m;

    public GamificationGlobalController(IMessenger m) => _m = m;

    [StudentAbility("self.view_leaderboards")]
    [HttpGet("leaderboard"), ProducesResponseType(typeof(BoardDto), 200)]
    public async Task<BoardDto> Global([FromQuery] string period = "month", [FromQuery] int limit = 20, CancellationToken ct = default) => await _m.Send(new GamificationExtrasGlobalBoardRequest(period, limit), ct);

    /// <summary>Cross-family competitions involving any family (gamification.cross_family_manage).</summary>
    [HttpGet("cross-family-competitions"), ProducesResponseType(typeof(PagedResult<CompetitionDto>), 200)]
    public async Task<PagedResult<CompetitionDto>> CrossFamilyCompetitions([FromQuery] PageQuery p, [FromQuery] string? status, CancellationToken ct) => await _m.Send(new GamificationCompetitionsCrossFamilyCompetitionsRequest(p, status), ct);

    /// <summary>Creates a cross-family competition from at least two participating families (gamification.cross_family_manage).</summary>
    [HttpPost("cross-family-competitions"), ProducesResponseType(typeof(CompetitionDto), 201)]
    public async Task<IActionResult> CreateCrossFamilyCompetition(CompetitionWrite w, CancellationToken ct) => (await _m.Send(new GamificationCompetitionsCreateCrossFamilyCompetitionRequest(w), ct)).ToActionResult();

    /// <summary>Edits a cross-family competition (scope must stay crossFamily).</summary>
    [HttpPut("cross-family-competitions/{id:guid}"), ProducesResponseType(typeof(CompetitionDto), 200)]
    public async Task<CompetitionDto> UpdateCrossFamilyCompetition(Guid id, CompetitionWrite w, CancellationToken ct) => await _m.Send(new GamificationCompetitionsUpdateCrossFamilyCompetitionRequest(id, w), ct);

    /// <summary>Soft-deletes a cross-family competition.</summary>
    [HttpDelete("cross-family-competitions/{id:guid}")]
    public async Task<IActionResult> DeleteCrossFamilyCompetition(Guid id, CancellationToken ct) => (await _m.Send(new GamificationCompetitionsDeleteCrossFamilyCompetitionRequest(id), ct)).ToActionResult();

    /// <summary>Publishes (draft → active) or ends/cancels/pauses/archives a cross-family competition.</summary>
    [HttpPost("cross-family-competitions/{id:guid}/{op:regex(^(publish|end|cancel|pause|resume|archive|draft)$)}"), ProducesResponseType(typeof(CompetitionDto), 200)]
    public async Task<CompetitionDto> CrossFamilyCompetitionAction(Guid id, string op, CancellationToken ct) => await _m.Send(new GamificationCompetitionsCrossFamilyCompetitionActionRequest(id, op), ct);

    /// <summary>A student of a participating family joins an open cross-family competition.</summary>
    [StudentAbility("self.join_challenges")]
    [HttpPost("cross-family-competitions/{id:guid}/join")]
    public async Task<IActionResult> JoinCross(Guid id, CancellationToken ct) => (await _m.Send(new GamificationExtrasJoinCrossRequest(id), ct)).ToActionResult();

    /// <summary>Cross-family competition board: approved linked-challenge points, names and ranks only.</summary>
    [StudentAbility("self.view_leaderboards")]
    [HttpGet("cross-family-competitions/{id:guid}/board"), ProducesResponseType(typeof(BoardDto), 200)]
    public async Task<BoardDto> CrossBoard(Guid id, [FromQuery] int limit = 20, CancellationToken ct = default) => await _m.Send(new GamificationExtrasCrossBoardRequest(id, limit), ct);

    /// <summary>Awards prizes to a cross-family competition's top students once (each in their own family ledger).</summary>
    [HttpPost("cross-family-competitions/{id:guid}/publish-results"), ProducesResponseType(typeof(PublishResultsDto), 200)]
    public async Task<PublishResultsDto> PublishCrossResults(Guid id, CancellationToken ct) => await _m.Send(new GamificationExtrasPublishCrossResultsRequest(id), ct);
}
