using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Features;
using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;
using System.Security.Cryptography;
using System.Text.Json;
using Saleeb.Application.Modules.Identity.Contracts;
using Saleeb.Application.Modules.Accounts;

namespace Saleeb.Application.Modules.Accounts;

public sealed record AccountsListRequest(PageQuery p, string? role, Guid? familyId, Guid? groupId, bool? active) : IRequest<PagedResult<AccountRowDto>>;
public sealed class AccountsListHandler(AccountsOperations ops) : IRequestHandler<AccountsListRequest, PagedResult<AccountRowDto>>
{
    public Task<PagedResult<AccountRowDto>> Handle(AccountsListRequest request, CancellationToken ct) => ops.List(request.p, request.role, request.familyId, request.groupId, request.active, ct);
}

public sealed record AccountsGetRequest(Guid id) : IRequest<AccountDetailDto>;
public sealed class AccountsGetHandler(AccountsOperations ops) : IRequestHandler<AccountsGetRequest, AccountDetailDto>
{
    public Task<AccountDetailDto> Handle(AccountsGetRequest request, CancellationToken ct) => ops.Get(request.id, ct);
}

public sealed record AccountsPendingStudentRegistrationsRequest(Guid? familyId, Guid? groupId) : IRequest<List<PendingStudentRegistrationDto>>;
public sealed class AccountsPendingStudentRegistrationsHandler(AccountsOperations ops) : IRequestHandler<AccountsPendingStudentRegistrationsRequest, List<PendingStudentRegistrationDto>>
{
    public Task<List<PendingStudentRegistrationDto>> Handle(AccountsPendingStudentRegistrationsRequest request, CancellationToken ct) => ops.PendingStudentRegistrations(request.familyId, request.groupId, ct);
}

public sealed record AccountsReviewStudentRegistrationRequest(Guid id, RegistrationReviewRequest r) : IRequest<ApiResult>;
public sealed class AccountsReviewStudentRegistrationHandler(AccountsOperations ops) : IRequestHandler<AccountsReviewStudentRegistrationRequest, ApiResult>
{
    public Task<ApiResult> Handle(AccountsReviewStudentRegistrationRequest request, CancellationToken ct) => ops.ReviewStudentRegistration(request.id, request.r, ct);
}

public sealed record AccountsCreateRequest(CreateAccountRequest r) : IRequest<ApiResult>;
public sealed class AccountsCreateHandler(AccountsOperations ops) : IRequestHandler<AccountsCreateRequest, ApiResult>
{
    public Task<ApiResult> Handle(AccountsCreateRequest request, CancellationToken ct) => ops.Create(request.r, ct);
}

public sealed record AccountsUpdateRequest(Guid id, UpdateAccountRequest r) : IRequest<AccountDetailDto>;
public sealed class AccountsUpdateHandler(AccountsOperations ops) : IRequestHandler<AccountsUpdateRequest, AccountDetailDto>
{
    public Task<AccountDetailDto> Handle(AccountsUpdateRequest request, CancellationToken ct) => ops.Update(request.id, request.r, ct);
}

public sealed record AccountsSetStatusRequest(Guid id, StatusRequest r) : IRequest<ApiResult>;
public sealed class AccountsSetStatusHandler(AccountsOperations ops) : IRequestHandler<AccountsSetStatusRequest, ApiResult>
{
    public Task<ApiResult> Handle(AccountsSetStatusRequest request, CancellationToken ct) => ops.SetStatus(request.id, request.r, ct);
}

public sealed record AccountsResetPasswordRequest(Guid id) : IRequest<TempPasswordDto>;
public sealed class AccountsResetPasswordHandler(AccountsOperations ops) : IRequestHandler<AccountsResetPasswordRequest, TempPasswordDto>
{
    public Task<TempPasswordDto> Handle(AccountsResetPasswordRequest request, CancellationToken ct) => ops.ResetPassword(request.id, ct);
}

public sealed record AccountsSetPasswordRequest(Guid id, SetPasswordRequest r) : IRequest<ApiResult>;
public sealed class AccountsSetPasswordHandler(AccountsOperations ops) : IRequestHandler<AccountsSetPasswordRequest, ApiResult>
{
    public Task<ApiResult> Handle(AccountsSetPasswordRequest request, CancellationToken ct) => ops.SetPassword(request.id, request.r, ct);
}

public sealed record AccountsDeleteRequest(Guid id) : IRequest<ApiResult>;
public sealed class AccountsDeleteHandler(AccountsOperations ops) : IRequestHandler<AccountsDeleteRequest, ApiResult>
{
    public Task<ApiResult> Handle(AccountsDeleteRequest request, CancellationToken ct) => ops.Delete(request.id, ct);
}

public sealed record AccountsReassignRequest(ReassignRequest r) : IRequest<ApiResult>;
public sealed class AccountsReassignHandler(AccountsOperations ops) : IRequestHandler<AccountsReassignRequest, ApiResult>
{
    public Task<ApiResult> Handle(AccountsReassignRequest request, CancellationToken ct) => ops.Reassign(request.r, ct);
}

public sealed record AccountsAuthorizeCopyRequest(CopyLogRequest r) : IRequest<ApiResult>;
public sealed class AccountsAuthorizeCopyHandler(AccountsOperations ops) : IRequestHandler<AccountsAuthorizeCopyRequest, ApiResult>
{
    public Task<ApiResult> Handle(AccountsAuthorizeCopyRequest request, CancellationToken ct) => ops.AuthorizeCopy(request.r, ct);
}

public sealed record AccountsAuthorizeTemplateDownloadRequest : IRequest<bool>;
public sealed class AccountsAuthorizeTemplateDownloadHandler(AccountsOperations ops) : IRequestHandler<AccountsAuthorizeTemplateDownloadRequest, bool>
{
    public async Task<bool> Handle(AccountsAuthorizeTemplateDownloadRequest request, CancellationToken ct) { await ops.AuthorizeTemplateDownload(ct); return true; }
}

public sealed record AccountsPreviewImportRequest(List<UserImportRowInput> rows) : IRequest<UserImportPreviewDto>;
public sealed class AccountsPreviewImportHandler(AccountsOperations ops) : IRequestHandler<AccountsPreviewImportRequest, UserImportPreviewDto>
{
    public Task<UserImportPreviewDto> Handle(AccountsPreviewImportRequest request, CancellationToken ct) => ops.PreviewImport(request.rows, ct);
}

public sealed record AccountsImportUsersRequest(List<UserImportRowInput> rows) : IRequest<UserImportResultDto>;
public sealed class AccountsImportUsersHandler(AccountsOperations ops) : IRequestHandler<AccountsImportUsersRequest, UserImportResultDto>
{
    public Task<UserImportResultDto> Handle(AccountsImportUsersRequest request, CancellationToken ct) => ops.ImportUsers(request.rows, ct);
}

public sealed record AccountsExportRealDataRequest(UserDataExportRequest request) : IRequest<List<UserDataExportRow>>;
public sealed class AccountsExportRealDataHandler(AccountsOperations ops) : IRequestHandler<AccountsExportRealDataRequest, List<UserDataExportRow>>
{
    public Task<List<UserDataExportRow>> Handle(AccountsExportRealDataRequest request, CancellationToken ct) => ops.ExportRealData(request.request, ct);
}

public sealed record AccountsHistoryRequest : IRequest<List<AccountHistoryDto>>;
public sealed class AccountsHistoryHandler(AccountsOperations ops) : IRequestHandler<AccountsHistoryRequest, List<AccountHistoryDto>>
{
    public Task<List<AccountHistoryDto>> Handle(AccountsHistoryRequest request, CancellationToken ct) => ops.History(ct);
}
