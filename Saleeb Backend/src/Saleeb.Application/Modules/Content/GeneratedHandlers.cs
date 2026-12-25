using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Features;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using System.ComponentModel.DataAnnotations;
using System.Text.Json;
using Saleeb.Application.Modules.Content;
using System.Text.Json.Nodes;

namespace Saleeb.Application.Modules.Content;

public sealed record AboutListRequest : IRequest<List<AboutDto>>;
public sealed class AboutListHandler(AboutOperations ops) : IRequestHandler<AboutListRequest, List<AboutDto>>
{
    public Task<List<AboutDto>> Handle(AboutListRequest request, CancellationToken ct) => ops.List(ct);
}

public sealed record AboutUpsertRequest(AboutWrite w) : IRequest<AboutDto>;
public sealed class AboutUpsertHandler(AboutOperations ops) : IRequestHandler<AboutUpsertRequest, AboutDto>
{
    public Task<AboutDto> Handle(AboutUpsertRequest request, CancellationToken ct) => ops.Upsert(request.w, ct);
}

public sealed record AboutDeleteRequest(Guid id) : IRequest<ApiResult>;
public sealed class AboutDeleteHandler(AboutOperations ops) : IRequestHandler<AboutDeleteRequest, ApiResult>
{
    public Task<ApiResult> Handle(AboutDeleteRequest request, CancellationToken ct) => ops.Delete(request.id, ct);
}

public sealed record DailyVerseListRequest(Guid familyId) : IRequest<JsonArray>;
public sealed class DailyVerseListHandler(DailyVerseOperations ops) : IRequestHandler<DailyVerseListRequest, JsonArray>
{
    public Task<JsonArray> Handle(DailyVerseListRequest request, CancellationToken ct) => ops.List(request.familyId, ct);
}

public sealed record DailyVerseCreateRequest(JsonObject body) : IRequest<JsonObject>;
public sealed class DailyVerseCreateHandler(DailyVerseOperations ops) : IRequestHandler<DailyVerseCreateRequest, JsonObject>
{
    public Task<JsonObject> Handle(DailyVerseCreateRequest request, CancellationToken ct) => ops.Create(request.body, ct);
}

public sealed record DailyVerseUpdateRequest(Guid id, JsonObject body) : IRequest<JsonObject>;
public sealed class DailyVerseUpdateHandler(DailyVerseOperations ops) : IRequestHandler<DailyVerseUpdateRequest, JsonObject>
{
    public Task<JsonObject> Handle(DailyVerseUpdateRequest request, CancellationToken ct) => ops.Update(request.id, request.body, ct);
}

public sealed record DailyVerseDeleteRequest(Guid id) : IRequest<ApiResult>;
public sealed class DailyVerseDeleteHandler(DailyVerseOperations ops) : IRequestHandler<DailyVerseDeleteRequest, ApiResult>
{
    public Task<ApiResult> Handle(DailyVerseDeleteRequest request, CancellationToken ct) => ops.Delete(request.id, ct);
}

public sealed record DailyVerseMoveRequest(Guid id, string action, string? decision, string? comment) : IRequest<JsonObject>;
public sealed class DailyVerseMoveHandler(DailyVerseOperations ops) : IRequestHandler<DailyVerseMoveRequest, JsonObject>
{
    public Task<JsonObject> Handle(DailyVerseMoveRequest request, CancellationToken ct) => ops.Move(request.id, request.action, request.decision, request.comment, ct);
}

public sealed record DailyVerseReorderRequest(Guid familyId, List<Guid> orderedIds) : IRequest<ApiResult>;
public sealed class DailyVerseReorderHandler(DailyVerseOperations ops) : IRequestHandler<DailyVerseReorderRequest, ApiResult>
{
    public Task<ApiResult> Handle(DailyVerseReorderRequest request, CancellationToken ct) => ops.Reorder(request.familyId, request.orderedIds, ct);
}

public sealed record DailyVerseCopyRequest(Guid id, Guid toFamilyId) : IRequest<JsonObject>;
public sealed class DailyVerseCopyHandler(DailyVerseOperations ops) : IRequestHandler<DailyVerseCopyRequest, JsonObject>
{
    public Task<JsonObject> Handle(DailyVerseCopyRequest request, CancellationToken ct) => ops.Copy(request.id, request.toFamilyId, ct);
}

public sealed record DailyVerseCurrentRequest(Guid? familyId) : IRequest<JsonObject>;
public sealed class DailyVerseCurrentHandler(DailyVerseOperations ops) : IRequestHandler<DailyVerseCurrentRequest, JsonObject>
{
    public Task<JsonObject> Handle(DailyVerseCurrentRequest request, CancellationToken ct) => ops.Current(request.familyId, ct);
}

public sealed record DailyVerseCurrentForStudentRequest(Guid studentId) : IRequest<JsonObject>;
public sealed class DailyVerseCurrentForStudentHandler(DailyVerseOperations ops) : IRequestHandler<DailyVerseCurrentForStudentRequest, JsonObject>
{
    public Task<JsonObject> Handle(DailyVerseCurrentForStudentRequest request, CancellationToken ct) => ops.CurrentForStudent(request.studentId, ct);
}

public sealed record DailyVerseNextFreeStartRequest(Guid familyId) : IRequest<string>;
public sealed class DailyVerseNextFreeStartHandler(DailyVerseOperations ops) : IRequestHandler<DailyVerseNextFreeStartRequest, string>
{
    public Task<string> Handle(DailyVerseNextFreeStartRequest request, CancellationToken ct) => ops.NextFreeStart(request.familyId, ct);
}

public sealed record DailyVerseFallbackRequest(Guid familyId) : IRequest<string>;
public sealed class DailyVerseFallbackHandler(DailyVerseOperations ops) : IRequestHandler<DailyVerseFallbackRequest, string>
{
    public Task<string> Handle(DailyVerseFallbackRequest request, CancellationToken ct) => ops.Fallback(request.familyId, ct);
}

public sealed record DailyVerseSetFallbackRequest(Guid familyId, string value) : IRequest<ApiResult>;
public sealed class DailyVerseSetFallbackHandler(DailyVerseOperations ops) : IRequestHandler<DailyVerseSetFallbackRequest, ApiResult>
{
    public Task<ApiResult> Handle(DailyVerseSetFallbackRequest request, CancellationToken ct) => ops.SetFallback(request.familyId, request.value, ct);
}

public sealed record DashboardGetRequest(Guid familyId) : IRequest<DashboardDto>;
public sealed class DashboardGetHandler(DashboardOperations ops) : IRequestHandler<DashboardGetRequest, DashboardDto>
{
    public Task<DashboardDto> Handle(DashboardGetRequest request, CancellationToken ct) => ops.Get(request.familyId, ct);
}

public sealed record HomeMeRequest(Guid familyId) : IRequest<StudentHomeDto>;
public sealed class HomeMeHandler(HomeOperations ops) : IRequestHandler<HomeMeRequest, StudentHomeDto>
{
    public Task<StudentHomeDto> Handle(HomeMeRequest request, CancellationToken ct) => ops.Me(request.familyId, ct);
}

public sealed record HomeDraftRequest(Guid familyId) : IRequest<HomeConfigDto>;
public sealed class HomeDraftHandler(HomeOperations ops) : IRequestHandler<HomeDraftRequest, HomeConfigDto>
{
    public Task<HomeConfigDto> Handle(HomeDraftRequest request, CancellationToken ct) => ops.Draft(request.familyId, ct);
}

public sealed record HomeSaveDraftRequest(Guid familyId, HomeWrite w) : IRequest<HomeConfigDto>;
public sealed class HomeSaveDraftHandler(HomeOperations ops) : IRequestHandler<HomeSaveDraftRequest, HomeConfigDto>
{
    public Task<HomeConfigDto> Handle(HomeSaveDraftRequest request, CancellationToken ct) => ops.SaveDraft(request.familyId, request.w, ct);
}

public sealed record HomePublishRequest(Guid familyId) : IRequest<HomeConfigDto>;
public sealed class HomePublishHandler(HomeOperations ops) : IRequestHandler<HomePublishRequest, HomeConfigDto>
{
    public Task<HomeConfigDto> Handle(HomePublishRequest request, CancellationToken ct) => ops.Publish(request.familyId, ct);
}

public sealed record HomeHistoryRequest(Guid familyId, PageQuery p) : IRequest<PagedResult<HomeHistoryDto>>;
public sealed class HomeHistoryHandler(HomeOperations ops) : IRequestHandler<HomeHistoryRequest, PagedResult<HomeHistoryDto>>
{
    public Task<PagedResult<HomeHistoryDto>> Handle(HomeHistoryRequest request, CancellationToken ct) => ops.History(request.familyId, request.p, ct);
}

public sealed record HomeRestoreRequest(Guid familyId, Guid id) : IRequest<HomeConfigDto>;
public sealed class HomeRestoreHandler(HomeOperations ops) : IRequestHandler<HomeRestoreRequest, HomeConfigDto>
{
    public Task<HomeConfigDto> Handle(HomeRestoreRequest request, CancellationToken ct) => ops.Restore(request.familyId, request.id, ct);
}

public sealed record HomeHistoryItemRequest(Guid familyId, Guid id) : IRequest<HomeHistoryDto>;
public sealed class HomeHistoryItemHandler(HomeOperations ops) : IRequestHandler<HomeHistoryItemRequest, HomeHistoryDto>
{
    public Task<HomeHistoryDto> Handle(HomeHistoryItemRequest request, CancellationToken ct) => ops.HistoryItem(request.familyId, request.id, ct);
}

public sealed record HomeWorkflowRequest(Guid familyId) : IRequest<HomeWorkflowDto>;
public sealed class HomeWorkflowHandler(HomeOperations ops) : IRequestHandler<HomeWorkflowRequest, HomeWorkflowDto>
{
    public Task<HomeWorkflowDto> Handle(HomeWorkflowRequest request, CancellationToken ct) => ops.Workflow(request.familyId, ct);
}

public sealed record HomeSubmitRequest(Guid familyId) : IRequest<HomeWorkflowDto>;
public sealed class HomeSubmitHandler(HomeOperations ops) : IRequestHandler<HomeSubmitRequest, HomeWorkflowDto>
{
    public Task<HomeWorkflowDto> Handle(HomeSubmitRequest request, CancellationToken ct) => ops.Submit(request.familyId, ct);
}

public sealed record HomeReviewRequest(Guid familyId, string decision, string? comment) : IRequest<HomeWorkflowDto>;
public sealed class HomeReviewHandler(HomeOperations ops) : IRequestHandler<HomeReviewRequest, HomeWorkflowDto>
{
    public Task<HomeWorkflowDto> Handle(HomeReviewRequest request, CancellationToken ct) => ops.Review(request.familyId, request.decision, request.comment, ct);
}

public sealed record HomePublishAtRequest(Guid familyId, DateTime? at) : IRequest<HomeWorkflowDto>;
public sealed class HomePublishAtHandler(HomeOperations ops) : IRequestHandler<HomePublishAtRequest, HomeWorkflowDto>
{
    public Task<HomeWorkflowDto> Handle(HomePublishAtRequest request, CancellationToken ct) => ops.PublishAt(request.familyId, request.at, ct);
}

public sealed record HomeCancelScheduleRequest(Guid familyId) : IRequest<HomeWorkflowDto>;
public sealed class HomeCancelScheduleHandler(HomeOperations ops) : IRequestHandler<HomeCancelScheduleRequest, HomeWorkflowDto>
{
    public Task<HomeWorkflowDto> Handle(HomeCancelScheduleRequest request, CancellationToken ct) => ops.CancelSchedule(request.familyId, ct);
}

public sealed record HomeUnpublishRequest(Guid familyId) : IRequest<HomeWorkflowDto>;
public sealed class HomeUnpublishHandler(HomeOperations ops) : IRequestHandler<HomeUnpublishRequest, HomeWorkflowDto>
{
    public Task<HomeWorkflowDto> Handle(HomeUnpublishRequest request, CancellationToken ct) => ops.Unpublish(request.familyId, ct);
}

public sealed record HomeResetToDefaultRequest(Guid familyId) : IRequest<HomeConfigDto>;
public sealed class HomeResetToDefaultHandler(HomeOperations ops) : IRequestHandler<HomeResetToDefaultRequest, HomeConfigDto>
{
    public Task<HomeConfigDto> Handle(HomeResetToDefaultRequest request, CancellationToken ct) => ops.ResetToDefault(request.familyId, ct);
}

public sealed record HomeCopyFromRequest(Guid toFamilyId, Guid fromFamilyId) : IRequest<HomeConfigDto>;
public sealed class HomeCopyFromHandler(HomeOperations ops) : IRequestHandler<HomeCopyFromRequest, HomeConfigDto>
{
    public Task<HomeConfigDto> Handle(HomeCopyFromRequest request, CancellationToken ct) => ops.CopyFrom(request.toFamilyId, request.fromFamilyId, ct);
}

public sealed record HomeOptionsRequest(string source) : IRequest<List<HomeRefOptionDto>>;
public sealed class HomeOptionsHandler(HomeOperations ops) : IRequestHandler<HomeOptionsRequest, List<HomeRefOptionDto>>
{
    public Task<List<HomeRefOptionDto>> Handle(HomeOptionsRequest request, CancellationToken ct) => ops.Options(request.source, ct);
}

public sealed record HomeResolveRequest(string source, string refId) : IRequest<HomeResolvedDto?>;
public sealed class HomeResolveHandler(HomeOperations ops) : IRequestHandler<HomeResolveRequest, HomeResolvedDto?>
{
    public Task<HomeResolvedDto?> Handle(HomeResolveRequest request, CancellationToken ct) => ops.Resolve(request.source, request.refId, ct);
}

public sealed record MediaUploadRequest(UploadedFile? file, Guid? familyId, string publicBaseUrl) : IRequest<ApiResult>;
public sealed class MediaUploadHandler(MediaOperations ops) : IRequestHandler<MediaUploadRequest, ApiResult>
{
    public Task<ApiResult> Handle(MediaUploadRequest request, CancellationToken ct) => ops.Upload(request.file, request.familyId, request.publicBaseUrl, ct);
}

public sealed record MediaListRequest(PageQuery p, Guid? familyId, string publicBaseUrl) : IRequest<PagedResult<MediaDto>>;
public sealed class MediaListHandler(MediaOperations ops) : IRequestHandler<MediaListRequest, PagedResult<MediaDto>>
{
    public Task<PagedResult<MediaDto>> Handle(MediaListRequest request, CancellationToken ct) => ops.List(request.p, request.familyId, request.publicBaseUrl, ct);
}

public sealed record MediaDeleteRequest(Guid id) : IRequest<ApiResult>;
public sealed class MediaDeleteHandler(MediaOperations ops) : IRequestHandler<MediaDeleteRequest, ApiResult>
{
    public Task<ApiResult> Handle(MediaDeleteRequest request, CancellationToken ct) => ops.Delete(request.id, ct);
}

public sealed record OnboardingPublishedRequest : IRequest<JsonElement?>;
public sealed class OnboardingPublishedHandler(OnboardingOperations ops) : IRequestHandler<OnboardingPublishedRequest, JsonElement?>
{
    public Task<JsonElement?> Handle(OnboardingPublishedRequest request, CancellationToken ct) => ops.Published(ct);
}

public sealed record OnboardingDraftRequest : IRequest<OnboardingDraftDto?>;
public sealed class OnboardingDraftHandler(OnboardingOperations ops) : IRequestHandler<OnboardingDraftRequest, OnboardingDraftDto?>
{
    public Task<OnboardingDraftDto?> Handle(OnboardingDraftRequest request, CancellationToken ct) => ops.Draft(ct);
}

public sealed record OnboardingSaveDraftRequest(JsonElement config) : IRequest<OnboardingDraftDto>;
public sealed class OnboardingSaveDraftHandler(OnboardingOperations ops) : IRequestHandler<OnboardingSaveDraftRequest, OnboardingDraftDto>
{
    public Task<OnboardingDraftDto> Handle(OnboardingSaveDraftRequest request, CancellationToken ct) => ops.SaveDraft(request.config, ct);
}

public sealed record OnboardingPublishRequest : IRequest<JsonElement>;
public sealed class OnboardingPublishHandler(OnboardingOperations ops) : IRequestHandler<OnboardingPublishRequest, JsonElement>
{
    public Task<JsonElement> Handle(OnboardingPublishRequest request, CancellationToken ct) => ops.Publish(ct);
}

public sealed record OnboardingDiscardRequest : IRequest<ApiResult>;
public sealed class OnboardingDiscardHandler(OnboardingOperations ops) : IRequestHandler<OnboardingDiscardRequest, ApiResult>
{
    public Task<ApiResult> Handle(OnboardingDiscardRequest request, CancellationToken ct) => ops.Discard(ct);
}

public sealed record OnboardingResetRequest : IRequest<ApiResult>;
public sealed class OnboardingResetHandler(OnboardingOperations ops) : IRequestHandler<OnboardingResetRequest, ApiResult>
{
    public Task<ApiResult> Handle(OnboardingResetRequest request, CancellationToken ct) => ops.Reset(ct);
}

public sealed record TourPublishedRequest(Guid? familyId) : IRequest<JsonObject>;
public sealed class TourPublishedHandler(TourOperations ops) : IRequestHandler<TourPublishedRequest, JsonObject>
{
    public Task<JsonObject> Handle(TourPublishedRequest request, CancellationToken ct) => ops.Published(request.familyId, ct);
}

public sealed record TourDraftRequest(Guid familyId) : IRequest<JsonObject>;
public sealed class TourDraftHandler(TourOperations ops) : IRequestHandler<TourDraftRequest, JsonObject>
{
    public Task<JsonObject> Handle(TourDraftRequest request, CancellationToken ct) => ops.Draft(request.familyId, ct);
}

public sealed record TourSaveDraftRequest(Guid familyId, JsonObject config) : IRequest<ApiResult>;
public sealed class TourSaveDraftHandler(TourOperations ops) : IRequestHandler<TourSaveDraftRequest, ApiResult>
{
    public Task<ApiResult> Handle(TourSaveDraftRequest request, CancellationToken ct) => ops.SaveDraft(request.familyId, request.config, ct);
}

public sealed record TourWorkflowRequest(Guid familyId) : IRequest<JsonObject>;
public sealed class TourWorkflowHandler(TourOperations ops) : IRequestHandler<TourWorkflowRequest, JsonObject>
{
    public Task<JsonObject> Handle(TourWorkflowRequest request, CancellationToken ct) => ops.Workflow(request.familyId, ct);
}

public sealed record TourSubmitRequest(Guid familyId) : IRequest<ApiResult>;
public sealed class TourSubmitHandler(TourOperations ops) : IRequestHandler<TourSubmitRequest, ApiResult>
{
    public Task<ApiResult> Handle(TourSubmitRequest request, CancellationToken ct) => ops.Submit(request.familyId, ct);
}

public sealed record TourReviewActionRequest(Guid familyId, string decision, string? comment) : IRequest<ApiResult>;
public sealed class TourReviewActionHandler(TourOperations ops) : IRequestHandler<TourReviewActionRequest, ApiResult>
{
    public Task<ApiResult> Handle(TourReviewActionRequest request, CancellationToken ct) => ops.Review(request.familyId, request.decision, request.comment, ct);
}

public sealed record TourPublishActionRequest(Guid familyId, DateTime? at, List<string>? reshow) : IRequest<ApiResult>;
public sealed class TourPublishActionHandler(TourOperations ops) : IRequestHandler<TourPublishActionRequest, ApiResult>
{
    public Task<ApiResult> Handle(TourPublishActionRequest request, CancellationToken ct) => ops.Publish(request.familyId, request.at, request.reshow, ct);
}

public sealed record TourScheduleRequest(Guid familyId) : IRequest<JsonObject>;
public sealed class TourScheduleHandler(TourOperations ops) : IRequestHandler<TourScheduleRequest, JsonObject>
{
    public Task<JsonObject> Handle(TourScheduleRequest request, CancellationToken ct) => ops.Schedule(request.familyId, ct);
}

public sealed record TourCancelScheduleRequest(Guid familyId) : IRequest<ApiResult>;
public sealed class TourCancelScheduleHandler(TourOperations ops) : IRequestHandler<TourCancelScheduleRequest, ApiResult>
{
    public Task<ApiResult> Handle(TourCancelScheduleRequest request, CancellationToken ct) => ops.CancelSchedule(request.familyId, ct);
}

public sealed record TourUnpublishRequest(Guid familyId) : IRequest<ApiResult>;
public sealed class TourUnpublishHandler(TourOperations ops) : IRequestHandler<TourUnpublishRequest, ApiResult>
{
    public Task<ApiResult> Handle(TourUnpublishRequest request, CancellationToken ct) => ops.Unpublish(request.familyId, ct);
}

public sealed record TourDiscardRequest(Guid familyId) : IRequest<ApiResult>;
public sealed class TourDiscardHandler(TourOperations ops) : IRequestHandler<TourDiscardRequest, ApiResult>
{
    public Task<ApiResult> Handle(TourDiscardRequest request, CancellationToken ct) => ops.Discard(request.familyId, ct);
}

public sealed record TourResetRequest(Guid familyId) : IRequest<ApiResult>;
public sealed class TourResetHandler(TourOperations ops) : IRequestHandler<TourResetRequest, ApiResult>
{
    public Task<ApiResult> Handle(TourResetRequest request, CancellationToken ct) => ops.Reset(request.familyId, ct);
}

public sealed record TourCopyRequest(Guid from, Guid to) : IRequest<ApiResult>;
public sealed class TourCopyHandler(TourOperations ops) : IRequestHandler<TourCopyRequest, ApiResult>
{
    public Task<ApiResult> Handle(TourCopyRequest request, CancellationToken ct) => ops.Copy(request.from, request.to, ct);
}

public sealed record TourStatsRequest(Guid familyId) : IRequest<JsonObject>;
public sealed class TourStatsHandler(TourOperations ops) : IRequestHandler<TourStatsRequest, JsonObject>
{
    public Task<JsonObject> Handle(TourStatsRequest request, CancellationToken ct) => ops.Stats(request.familyId, ct);
}

public sealed record TourSummaryRequest(Guid familyId) : IRequest<JsonObject>;
public sealed class TourSummaryHandler(TourOperations ops) : IRequestHandler<TourSummaryRequest, JsonObject>
{
    public Task<JsonObject> Handle(TourSummaryRequest request, CancellationToken ct) => ops.Summary(request.familyId, ct);
}

public sealed record TourGroupsRequest(Guid familyId) : IRequest<JsonArray>;
public sealed class TourGroupsHandler(TourOperations ops) : IRequestHandler<TourGroupsRequest, JsonArray>
{
    public Task<JsonArray> Handle(TourGroupsRequest request, CancellationToken ct) => ops.Groups(request.familyId, ct);
}

public sealed record TourPendingRequest(string? route, string? seasonId, string[] exclude) : IRequest<JsonObject>;
public sealed class TourPendingHandler(TourOperations ops) : IRequestHandler<TourPendingRequest, JsonObject>
{
    public Task<JsonObject> Handle(TourPendingRequest request, CancellationToken ct) => ops.Pending(request.route, request.seasonId, request.exclude, ct);
}

public sealed record TourMarkRequest(string campaignId, string what) : IRequest<ApiResult>;
public sealed class TourMarkHandler(TourOperations ops) : IRequestHandler<TourMarkRequest, ApiResult>
{
    public Task<ApiResult> Handle(TourMarkRequest request, CancellationToken ct) => ops.Mark(request.campaignId, request.what, ct);
}

public sealed record TourReplayableRequest : IRequest<JsonArray>;
public sealed class TourReplayableHandler(TourOperations ops) : IRequestHandler<TourReplayableRequest, JsonArray>
{
    public Task<JsonArray> Handle(TourReplayableRequest request, CancellationToken ct) => ops.Replayable(ct);
}

public sealed record TourPlanRequest(string campaignId, string? seasonId, Guid? familyId) : IRequest<JsonObject>;
public sealed class TourPlanHandler(TourOperations ops) : IRequestHandler<TourPlanRequest, JsonObject>
{
    public Task<JsonObject> Handle(TourPlanRequest request, CancellationToken ct) => ops.Plan(request.campaignId, request.seasonId, request.familyId, ct);
}
