using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Features;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;
using Saleeb.Application.Modules.Identity;
using System.Text.Json.Nodes;
using Saleeb.Application.Services;

namespace Saleeb.Application.Modules.Identity;

public sealed record AccountDeletionDeleteOwnAccountRequest(DeleteAccountRequest request) : IRequest<ApiResult>;
public sealed class AccountDeletionDeleteOwnAccountHandler(AccountDeletionOperations ops) : IRequestHandler<AccountDeletionDeleteOwnAccountRequest, ApiResult>
{
    public Task<ApiResult> Handle(AccountDeletionDeleteOwnAccountRequest request, CancellationToken ct) => ops.DeleteOwnAccount(request.request, ct);
}

public sealed record PasswordResetSubmitAsyncRequest(ResetSubmit r) : IRequest<bool>;
public sealed class PasswordResetSubmitAsyncHandler(PasswordResetOperations ops) : IRequestHandler<PasswordResetSubmitAsyncRequest, bool>
{
    public async Task<bool> Handle(PasswordResetSubmitAsyncRequest request, CancellationToken ct) { await ops.SubmitAsync(request.r, ct); return true; }
}

public sealed record PasswordResetListAsyncRequest(string? status, string? q) : IRequest<JsonArray>;
public sealed class PasswordResetListAsyncHandler(PasswordResetOperations ops) : IRequestHandler<PasswordResetListAsyncRequest, JsonArray>
{
    public Task<JsonArray> Handle(PasswordResetListAsyncRequest request, CancellationToken ct) => ops.ListAsync(request.status, request.q, ct);
}

public sealed record PasswordResetDetailAsyncRequest(Guid id) : IRequest<JsonObject>;
public sealed class PasswordResetDetailAsyncHandler(PasswordResetOperations ops) : IRequestHandler<PasswordResetDetailAsyncRequest, JsonObject>
{
    public Task<JsonObject> Handle(PasswordResetDetailAsyncRequest request, CancellationToken ct) => ops.DetailAsync(request.id, ct);
}

public sealed record PasswordResetPendingCountAsyncRequest : IRequest<int>;
public sealed class PasswordResetPendingCountAsyncHandler(PasswordResetOperations ops) : IRequestHandler<PasswordResetPendingCountAsyncRequest, int>
{
    public Task<int> Handle(PasswordResetPendingCountAsyncRequest request, CancellationToken ct) => ops.PendingCountAsync(ct);
}

public sealed record PasswordResetStartReviewAsyncRequest(Guid id) : IRequest<ApiResult>;
public sealed class PasswordResetStartReviewAsyncHandler(PasswordResetOperations ops) : IRequestHandler<PasswordResetStartReviewAsyncRequest, ApiResult>
{
    public Task<ApiResult> Handle(PasswordResetStartReviewAsyncRequest request, CancellationToken ct) => ops.StartReviewAsync(request.id, ct);
}

public sealed record PasswordResetApproveAsyncRequest(Guid id) : IRequest<ApiResult>;
public sealed class PasswordResetApproveAsyncHandler(PasswordResetOperations ops) : IRequestHandler<PasswordResetApproveAsyncRequest, ApiResult>
{
    public Task<ApiResult> Handle(PasswordResetApproveAsyncRequest request, CancellationToken ct) => ops.ApproveAsync(request.id, ct);
}

public sealed record PasswordResetRejectAsyncRequest(Guid id, string? note) : IRequest<ApiResult>;
public sealed class PasswordResetRejectAsyncHandler(PasswordResetOperations ops) : IRequestHandler<PasswordResetRejectAsyncRequest, ApiResult>
{
    public Task<ApiResult> Handle(PasswordResetRejectAsyncRequest request, CancellationToken ct) => ops.RejectAsync(request.id, request.note, ct);
}

public sealed record PasswordResetSetPasswordAsyncRequest(Guid id, string password) : IRequest<ApiResult>;
public sealed class PasswordResetSetPasswordAsyncHandler(PasswordResetOperations ops) : IRequestHandler<PasswordResetSetPasswordAsyncRequest, ApiResult>
{
    public Task<ApiResult> Handle(PasswordResetSetPasswordAsyncRequest request, CancellationToken ct) => ops.SetPasswordAsync(request.id, request.password, ct);
}

public sealed record PasswordResetGenerateTemporaryAsyncRequest(Guid id) : IRequest<string>;
public sealed class PasswordResetGenerateTemporaryAsyncHandler(PasswordResetOperations ops) : IRequestHandler<PasswordResetGenerateTemporaryAsyncRequest, string>
{
    public Task<string> Handle(PasswordResetGenerateTemporaryAsyncRequest request, CancellationToken ct) => ops.GenerateTemporaryAsync(request.id, ct);
}

public sealed record PasswordResetAddNoteAsyncRequest(Guid id, string text) : IRequest<ApiResult>;
public sealed class PasswordResetAddNoteAsyncHandler(PasswordResetOperations ops) : IRequestHandler<PasswordResetAddNoteAsyncRequest, ApiResult>
{
    public Task<ApiResult> Handle(PasswordResetAddNoteAsyncRequest request, CancellationToken ct) => ops.AddNoteAsync(request.id, request.text, ct);
}

public sealed record PasswordResetCancelAsyncRequest(Guid id) : IRequest<ApiResult>;
public sealed class PasswordResetCancelAsyncHandler(PasswordResetOperations ops) : IRequestHandler<PasswordResetCancelAsyncRequest, ApiResult>
{
    public Task<ApiResult> Handle(PasswordResetCancelAsyncRequest request, CancellationToken ct) => ops.CancelAsync(request.id, ct);
}

public sealed record PasswordResetHistoryAsyncRequest(Guid id) : IRequest<JsonArray>;
public sealed class PasswordResetHistoryAsyncHandler(PasswordResetOperations ops) : IRequestHandler<PasswordResetHistoryAsyncRequest, JsonArray>
{
    public Task<JsonArray> Handle(PasswordResetHistoryAsyncRequest request, CancellationToken ct) => ops.HistoryAsync(request.id, ct);
}
