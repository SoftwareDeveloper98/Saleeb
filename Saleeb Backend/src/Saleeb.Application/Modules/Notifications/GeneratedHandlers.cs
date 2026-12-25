using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Features;
using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;
using Saleeb.Application.Modules.Notifications;

namespace Saleeb.Application.Modules.Notifications;

public sealed record NotificationsListRequest(PageQuery p, bool? unread) : IRequest<PagedResult<NotificationDto>>;
public sealed class NotificationsListHandler(NotificationsOperations ops) : IRequestHandler<NotificationsListRequest, PagedResult<NotificationDto>>
{
    public Task<PagedResult<NotificationDto>> Handle(NotificationsListRequest request, CancellationToken ct) => ops.List(request.p, request.unread, ct);
}

public sealed record NotificationsUnreadRequest : IRequest<UnreadDto>;
public sealed class NotificationsUnreadHandler(NotificationsOperations ops) : IRequestHandler<NotificationsUnreadRequest, UnreadDto>
{
    public Task<UnreadDto> Handle(NotificationsUnreadRequest request, CancellationToken ct) => ops.Unread(ct);
}

public sealed record NotificationsReadRequest(Guid id) : IRequest<ApiResult>;
public sealed class NotificationsReadHandler(NotificationsOperations ops) : IRequestHandler<NotificationsReadRequest, ApiResult>
{
    public Task<ApiResult> Handle(NotificationsReadRequest request, CancellationToken ct) => ops.Read(request.id, ct);
}

public sealed record NotificationsReadAllRequest : IRequest<ApiResult>;
public sealed class NotificationsReadAllHandler(NotificationsOperations ops) : IRequestHandler<NotificationsReadAllRequest, ApiResult>
{
    public Task<ApiResult> Handle(NotificationsReadAllRequest request, CancellationToken ct) => ops.ReadAll(ct);
}

public sealed record NotificationsDeleteRequest(Guid id) : IRequest<ApiResult>;
public sealed class NotificationsDeleteHandler(NotificationsOperations ops) : IRequestHandler<NotificationsDeleteRequest, ApiResult>
{
    public Task<ApiResult> Handle(NotificationsDeleteRequest request, CancellationToken ct) => ops.Delete(request.id, ct);
}

public sealed record NotificationsRegisterTokenRequest(DeviceTokenWrite w) : IRequest<ApiResult>;
public sealed class NotificationsRegisterTokenHandler(NotificationsOperations ops) : IRequestHandler<NotificationsRegisterTokenRequest, ApiResult>
{
    public Task<ApiResult> Handle(NotificationsRegisterTokenRequest request, CancellationToken ct) => ops.RegisterToken(request.w, ct);
}

public sealed record NotificationsRemoveTokenRequest(string token) : IRequest<ApiResult>;
public sealed class NotificationsRemoveTokenHandler(NotificationsOperations ops) : IRequestHandler<NotificationsRemoveTokenRequest, ApiResult>
{
    public Task<ApiResult> Handle(NotificationsRemoveTokenRequest request, CancellationToken ct) => ops.RemoveToken(request.token, ct);
}
