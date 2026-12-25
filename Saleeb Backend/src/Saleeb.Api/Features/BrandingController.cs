using System.ComponentModel.DataAnnotations;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Options;
using Saleeb.Application.Branding;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Branding;

namespace Saleeb.Api.Features;

/// <param name="Name">Application name (default "أسرتي").</param>
/// <param name="Subtitle">Line under the name (default "على الله").</param>
/// <param name="LogoUrl">Absolute URL of the uploaded logo, or null = use the logo shipped with the app.</param>
/// <param name="Version">Changes whenever anything changes: clients use it to refresh their cache.</param>
public sealed record BrandingDto(string Name, string Subtitle, string? LogoUrl, string Version);
public sealed record BrandingWrite([Required, StringLength(40, MinimumLength = 1)] string Name, [Required, StringLength(80, MinimumLength = 1)] string Subtitle);

/// <summary>
/// Application branding (logo, name, subtitle). One configuration for the whole app: login and home read it.
/// Reading is public (the login screen needs it before sign-in); every change is admin only. Logic lives in <see cref="BrandingOperations"/>.
/// </summary>
[ApiController, Route("api/v1/branding"), Produces("application/json")]
public sealed class BrandingController : ControllerBase
{
    private readonly IMessenger _messenger; private readonly StorageOptions _st;
    public BrandingController(IMessenger messenger, IOptions<StorageOptions> st) { _messenger = messenger; _st = st.Value; }

    /// <summary>The current branding. Public; cacheable for a minute.</summary>
    [HttpGet, AllowAnonymous, ProducesResponseType(typeof(BrandingDto), 200)]
    public async Task<BrandingDto> Get(CancellationToken ct)
    {
        Response.Headers["Cache-Control"] = "public,max-age=60";
        return Map(await _messenger.Send(new BrandingGetAsyncRequest(), ct));
    }

    /// <summary>Saves name and subtitle (admin).</summary>
    [HttpPut, Authorize(Roles = Roles.Admin), ProducesResponseType(typeof(BrandingDto), 200)]
    public async Task<BrandingDto> Save(BrandingWrite w, CancellationToken ct) => Map(await _messenger.Send(new BrandingSaveAsyncRequest(w.Name, w.Subtitle), ct));

    /// <summary>Uploads or replaces the logo (admin). PNG, JPEG or WebP, up to 2 MB, 64–4096 px per side.</summary>
    [HttpPut("logo"), Authorize(Roles = Roles.Admin), RequestSizeLimit(3 * 1024 * 1024), Microsoft.AspNetCore.RateLimiting.EnableRateLimiting("write"), Consumes("multipart/form-data"), ProducesResponseType(typeof(BrandingDto), 200)]
    public async Task<BrandingDto> UploadLogo(IFormFile file, CancellationToken ct)
    {
        if (file == null || file.Length == 0) throw ApiException.Validation("file", "File is required.");
        if (file.Length > BrandingOperations.MaxLogoBytes) throw new ApiException(413, "file_too_large", "The logo must be at most 2 MB.");
        await using var ms = new MemoryStream();
        await file.CopyToAsync(ms, ct);
        return Map(await _messenger.Send(new BrandingSetLogoAsyncRequest(file.FileName, ms.ToArray()), ct));
    }

    /// <summary>Restores the defaults: name, subtitle and the logo shipped with the app (admin).</summary>
    [HttpDelete, Authorize(Roles = Roles.Admin), ProducesResponseType(typeof(BrandingDto), 200)]
    public async Task<BrandingDto> Reset(CancellationToken ct) => Map(await _messenger.Send(new BrandingResetAsyncRequest(), ct));

    private BrandingDto Map(BrandingState s) => new(s.Name, s.Subtitle, s.LogoFile == null ? null : MediaUrl(s.LogoFile), s.Version);

    private string MediaUrl(string stored) => (string.IsNullOrEmpty(_st.PublicBaseUrl) ? $"{Request.Scheme}://{Request.Host}" : _st.PublicBaseUrl.TrimEnd('/')) + "/media/" + stored;
}
