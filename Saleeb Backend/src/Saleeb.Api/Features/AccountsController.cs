using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Saleeb.Application.Common;
using Saleeb.Application.Features;
using System.ComponentModel.DataAnnotations;
using System.Text;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Accounts;

namespace Saleeb.Api.Features;



/// <summary>User accounts management (dashboard): list, create, edit, activate/deactivate, reset password.</summary>
[ApiController, Route("api/v1/accounts"), Authorize, Produces("application/json")]
public sealed class AccountsController : ControllerBase
{
    private readonly IMessenger _m;

    public AccountsController(IMessenger m) => _m = m;


    /// <summary>Users the caller may manage/see. Admin: everyone; secretary: members of their families; assistant/servant: students in their groups. Filters: role, familyId, groupId, active. Search matches name, phone, email, account id.</summary>
    [HttpGet, ProducesResponseType(typeof(PagedResult<AccountRowDto>), 200)]
    public async Task<PagedResult<AccountRowDto>> List([FromQuery] PageQuery p, [FromQuery] string? role, [FromQuery] Guid? familyId, [FromQuery] Guid? groupId, [FromQuery] bool? active, CancellationToken ct) => await _m.Send(new AccountsListRequest(p, role, familyId, groupId, active), ct);


    /// <summary>Student registrations awaiting review within the caller's family/group responsibility.</summary>
    [HttpGet("pending-registrations"), ProducesResponseType(typeof(List<PendingStudentRegistrationDto>), 200)]
    public async Task<List<PendingStudentRegistrationDto>> PendingRegistrations([FromQuery] Guid? familyId, [FromQuery] Guid? groupId, CancellationToken ct) => await _m.Send(new AccountsPendingStudentRegistrationsRequest(familyId, groupId), ct);

    /// <summary>Approves a pending registration or rejects it with a required reason. Only the assigned servant/assistant or the family secretary/admin may decide.</summary>
    [HttpPost("{id:guid}/registration-review")]
    public async Task<IActionResult> ReviewRegistration(Guid id, RegistrationReviewRequest r, CancellationToken ct) => (await _m.Send(new AccountsReviewStudentRegistrationRequest(id, r), ct)).ToActionResult();

    /// <summary>Downloads a fixed import template containing dummy values only. No account data is queried or exported.</summary>
    [HttpGet("import/template")]
    public async Task<IActionResult> DownloadImportTemplate([FromQuery] string format, CancellationToken ct)
    {
        await _m.Send(new AccountsAuthorizeTemplateDownloadRequest(), ct);
        if (format is not ("csv" or "xlsx")) throw ApiException.Validation("format", "Format must be csv or xlsx.");
        var bytes = AccountImportFiles.Template(format);
        var mime = format == "csv" ? AccountImportFiles.CsvMime : AccountImportFiles.XlsxMime;
        return File(bytes, mime, $"saleeb-users-template.{format}");
    }

    /// <summary>Previews one bounded CSV/XLSX file. Row details originate only from the uploaded file; existing user records are never returned.</summary>
    [HttpPost("import/preview"), Consumes("multipart/form-data")]
    [RequestSizeLimit(AccountImportFiles.MaxUploadBytes)]
    public async Task<UserImportPreviewDto> PreviewImport(IFormFile file, CancellationToken ct)
    {
        var rows = await ReadImport(file, ct);
        return await _m.Send(new AccountsPreviewImportRequest(rows), ct);
    }

    /// <summary>Revalidates and imports the valid rows from the reviewed CSV/XLSX file.</summary>
    [HttpPost("import"), Consumes("multipart/form-data")]
    [RequestSizeLimit(AccountImportFiles.MaxUploadBytes)]
    public async Task<UserImportResultDto> ImportUsers(IFormFile file, CancellationToken ct)
    {
        var rows = await ReadImport(file, ct);
        return await _m.Send(new AccountsImportUsersRequest(rows), ct);
    }

    /// <summary>System-admin-only real-user-data export. Fields and filters are audited server-side.</summary>
    [HttpPost("export-real-data")]
    public async Task<IActionResult> ExportRealData([FromBody] UserDataExportRequest request, CancellationToken ct)
    {
        var rows = await _m.Send(new AccountsExportRealDataRequest(request), ct);
        var bytes = request.Format == "xlsx"
            ? AccountImportFiles.ExportXlsx(request.Fields, rows)
            : AccountImportFiles.ExportCsv(request.Fields, rows);
        var mime = request.Format == "xlsx" ? AccountImportFiles.XlsxMime : AccountImportFiles.CsvMime;
        return File(bytes, mime, $"saleeb-users-export-{DateTime.UtcNow:yyyyMMdd-HHmmss}.{request.Format}");
    }

    private static async Task<List<UserImportRowInput>> ReadImport(IFormFile file, CancellationToken ct)
    {
        if (file == null || file.Length == 0) throw ApiException.Validation("file", "Choose a non-empty CSV or XLSX file.");
        if (file.Length > AccountImportFiles.MaxUploadBytes) throw ApiException.Validation("file", "The upload exceeds the 5 MB limit.");
        await using var stream = file.OpenReadStream();
        try { return AccountImportFiles.Parse(stream, file.FileName); }
        catch (InvalidDataException ex) { throw ApiException.Validation("file", ex.Message); }
        catch (DecoderFallbackException) { throw ApiException.Validation("file", "The CSV file must be valid UTF-8 text."); }
    }

    /// <summary>One account with profile fields. National id is only returned with permission accounts.view_national_id.</summary>
    [HttpGet("{id:guid}"), ProducesResponseType(typeof(AccountDetailDto), 200)]
    public async Task<AccountDetailDto> Get(Guid id, CancellationToken ct) => await _m.Send(new AccountsGetRequest(id), ct);


    /// <summary>Creates an account. The caller's role must outrank the new role (admin may create any staff/student) and hold accounts.create_{role}. When no password is supplied a temporary one is generated and returned ONCE; the user must change it at first login.</summary>
    [HttpPost, ProducesResponseType(typeof(CreatedAccountDto), 201)]
    public async Task<IActionResult> Create(CreateAccountRequest r, CancellationToken ct) => (await _m.Send(new AccountsCreateRequest(r), ct)).ToActionResult();


    /// <summary>Edits an account's profile. Only users below the caller (or the caller themselves, staff only) can be edited; national id needs accounts.edit_sensitive.</summary>
    [HttpPut("{id:guid}"), ProducesResponseType(typeof(AccountDetailDto), 200)]
    public async Task<AccountDetailDto> Update(Guid id, UpdateAccountRequest r, CancellationToken ct) => await _m.Send(new AccountsUpdateRequest(id, r), ct);


    /// <summary>Activates/deactivates an account (accounts.set_status). Deactivation revokes the user's sessions immediately. You cannot deactivate yourself.</summary>
    [HttpPut("{id:guid}/status")]
    public async Task<IActionResult> SetStatus(Guid id, StatusRequest r, CancellationToken ct) => (await _m.Send(new AccountsSetStatusRequest(id, r), ct)).ToActionResult();


    /// <summary>Generates a temporary password (returned once), forces a change at next login and revokes all sessions. Requires password_resets.generate_temporary.</summary>
    [HttpPost("{id:guid}/reset-password"), ProducesResponseType(typeof(TempPasswordDto), 200)]
    public async Task<TempPasswordDto> ResetPassword(Guid id, CancellationToken ct) => await _m.Send(new AccountsResetPasswordRequest(id), ct);

    /// <summary>The caller chooses the account's new password (password_resets.set_password); forces a change at next login and revokes all sessions.</summary>
    [HttpPost("{id:guid}/set-password")]
    public async Task<IActionResult> SetPassword(Guid id, SetPasswordRequest r, CancellationToken ct) => (await _m.Send(new AccountsSetPasswordRequest(id, r), ct)).ToActionResult();

    /// <summary>Moves students to another group of the same family (accounts.bulk_assign).</summary>
    [HttpPost("reassign")]
    public async Task<IActionResult> Reassign(ReassignRequest r, CancellationToken ct) => (await _m.Send(new AccountsReassignRequest(r), ct)).ToActionResult();

    /// <summary>Checks the copy/export permission for every account and records the copy (counts only).</summary>
    [HttpPost("copy-log")]
    public async Task<IActionResult> CopyLog(CopyLogRequest r, CancellationToken ct) => (await _m.Send(new AccountsAuthorizeCopyRequest(r), ct)).ToActionResult();

    /// <summary>Deletes an account (admin only; soft - the history stays).</summary>
    [HttpDelete("{id:guid}")]
    public async Task<IActionResult> Delete(Guid id, CancellationToken ct) => (await _m.Send(new AccountsDeleteRequest(id), ct)).ToActionResult();

    /// <summary>Recent account actions (accounts.view_history).</summary>
    [HttpGet("history")]
    public async Task<List<AccountHistoryDto>> History(CancellationToken ct) => await _m.Send(new AccountsHistoryRequest(), ct);
}
