using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Features;
using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;
using Saleeb.Application.Modules.Events;

namespace Saleeb.Application.Modules.Events;

public sealed record EventsListRequest(Guid familyId, PageQuery p, bool? upcoming, bool? published) : IRequest<PagedResult<EventDto>>;
public sealed class EventsListHandler(EventsOperations ops) : IRequestHandler<EventsListRequest, PagedResult<EventDto>>
{
    public Task<PagedResult<EventDto>> Handle(EventsListRequest request, CancellationToken ct) => ops.List(request.familyId, request.p, request.upcoming, request.published, ct);
}

public sealed record EventsCreateRequest(Guid familyId, EventWrite w) : IRequest<ApiResult>;
public sealed class EventsCreateHandler(EventsOperations ops) : IRequestHandler<EventsCreateRequest, ApiResult>
{
    public Task<ApiResult> Handle(EventsCreateRequest request, CancellationToken ct) => ops.Create(request.familyId, request.w, ct);
}

public sealed record EventsUpdateRequest(Guid familyId, Guid id, EventWrite w) : IRequest<EventDto>;
public sealed class EventsUpdateHandler(EventsOperations ops) : IRequestHandler<EventsUpdateRequest, EventDto>
{
    public Task<EventDto> Handle(EventsUpdateRequest request, CancellationToken ct) => ops.Update(request.familyId, request.id, request.w, ct);
}

public sealed record EventsPublishRequest(Guid familyId, Guid id, string op) : IRequest<ApiResult>;
public sealed class EventsPublishHandler(EventsOperations ops) : IRequestHandler<EventsPublishRequest, ApiResult>
{
    public Task<ApiResult> Handle(EventsPublishRequest request, CancellationToken ct) => ops.Publish(request.familyId, request.id, request.op, ct);
}

public sealed record EventsDeleteRequest(Guid familyId, Guid id) : IRequest<ApiResult>;
public sealed class EventsDeleteHandler(EventsOperations ops) : IRequestHandler<EventsDeleteRequest, ApiResult>
{
    public Task<ApiResult> Handle(EventsDeleteRequest request, CancellationToken ct) => ops.Delete(request.familyId, request.id, ct);
}

public sealed record EventsRegisterRequest(Guid familyId, Guid id) : IRequest<EventDto>;
public sealed class EventsRegisterHandler(EventsOperations ops) : IRequestHandler<EventsRegisterRequest, EventDto>
{
    public Task<EventDto> Handle(EventsRegisterRequest request, CancellationToken ct) => ops.Register(request.familyId, request.id, ct);
}

public sealed record EventsUnregisterRequest(Guid familyId, Guid id) : IRequest<ApiResult>;
public sealed class EventsUnregisterHandler(EventsOperations ops) : IRequestHandler<EventsUnregisterRequest, ApiResult>
{
    public Task<ApiResult> Handle(EventsUnregisterRequest request, CancellationToken ct) => ops.Unregister(request.familyId, request.id, ct);
}

public sealed record EventsRegistrationsRequest(Guid familyId, Guid id, PageQuery p) : IRequest<PagedResult<AttendeeDto>>;
public sealed class EventsRegistrationsHandler(EventsOperations ops) : IRequestHandler<EventsRegistrationsRequest, PagedResult<AttendeeDto>>
{
    public Task<PagedResult<AttendeeDto>> Handle(EventsRegistrationsRequest request, CancellationToken ct) => ops.Registrations(request.familyId, request.id, request.p, ct);
}

public sealed record EventsArchiveRequest(Guid familyId, Guid id, bool archived) : IRequest<ApiResult>;
public sealed class EventsArchiveHandler(EventsOperations ops) : IRequestHandler<EventsArchiveRequest, ApiResult>
{
    public Task<ApiResult> Handle(EventsArchiveRequest request, CancellationToken ct) => ops.Archive(request.familyId, request.id, request.archived, ct);
}

public sealed record EventsCandidatesRequest(Guid familyId, Guid id) : IRequest<List<EventCandidateDto>>;
public sealed class EventsCandidatesHandler(EventsOperations ops) : IRequestHandler<EventsCandidatesRequest, List<EventCandidateDto>>
{
    public Task<List<EventCandidateDto>> Handle(EventsCandidatesRequest request, CancellationToken ct) => ops.Candidates(request.familyId, request.id, ct);
}

public sealed record EventsAddRegistrationRequest(Guid familyId, Guid id, Guid userId) : IRequest<ApiResult>;
public sealed class EventsAddRegistrationHandler(EventsOperations ops) : IRequestHandler<EventsAddRegistrationRequest, ApiResult>
{
    public Task<ApiResult> Handle(EventsAddRegistrationRequest request, CancellationToken ct) => ops.AddRegistration(request.familyId, request.id, request.userId, ct);
}

public sealed record EventsRemoveRegistrationRequest(Guid familyId, Guid id, Guid userId) : IRequest<ApiResult>;
public sealed class EventsRemoveRegistrationHandler(EventsOperations ops) : IRequestHandler<EventsRemoveRegistrationRequest, ApiResult>
{
    public Task<ApiResult> Handle(EventsRemoveRegistrationRequest request, CancellationToken ct) => ops.RemoveRegistration(request.familyId, request.id, request.userId, ct);
}

public sealed record EventsSetAttendedRequest(Guid familyId, Guid id, Guid userId, bool attended) : IRequest<ApiResult>;
public sealed class EventsSetAttendedHandler(EventsOperations ops) : IRequestHandler<EventsSetAttendedRequest, ApiResult>
{
    public Task<ApiResult> Handle(EventsSetAttendedRequest request, CancellationToken ct) => ops.SetAttended(request.familyId, request.id, request.userId, request.attended, ct);
}

public sealed record EventsAnnounceRequest(Guid familyId, Guid id, string message) : IRequest<AnnounceResult>;
public sealed class EventsAnnounceHandler(EventsOperations ops) : IRequestHandler<EventsAnnounceRequest, AnnounceResult>
{
    public Task<AnnounceResult> Handle(EventsAnnounceRequest request, CancellationToken ct) => ops.Announce(request.familyId, request.id, request.message, ct);
}

public sealed record EventsHistoryRequest(Guid familyId, Guid id) : IRequest<List<EventLogDto>>;
public sealed class EventsHistoryHandler(EventsOperations ops) : IRequestHandler<EventsHistoryRequest, List<EventLogDto>>
{
    public Task<List<EventLogDto>> Handle(EventsHistoryRequest request, CancellationToken ct) => ops.History(request.familyId, request.id, ct);
}
