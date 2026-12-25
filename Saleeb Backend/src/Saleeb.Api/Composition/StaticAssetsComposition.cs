using Microsoft.AspNetCore.StaticFiles;
using Microsoft.Extensions.FileProviders;
using Saleeb.Application.Common;

namespace Saleeb.Api.Composition;

/// <summary>Maps bundled football assets and uploaded media under read-only static routes.</summary>
public static class StaticAssetsComposition
{
    public static WebApplication UseSaleebStaticAssets(this WebApplication app, IConfiguration cfg)
    {
        // Public, versioned football-club images are shipped with the API (not with Flutter).
        // StaticFileMiddleware supplies conditional requests/ETags; the one-day freshness window
        // allows a logo refresh without long-lived stale client caches.
        var footballAssetsRoot = Path.Combine(
            app.Environment.WebRootPath ?? Path.Combine(app.Environment.ContentRootPath, "wwwroot"),
            "assets");
        if (!Directory.Exists(footballAssetsRoot))
            throw new DirectoryNotFoundException($"Bundled football assets are missing: {footballAssetsRoot}");
        var footballContentTypes = new FileExtensionContentTypeProvider();
        footballContentTypes.Mappings[".webp"] = "image/webp";
        app.UseStaticFiles(new StaticFileOptions
        {
            FileProvider = new PhysicalFileProvider(footballAssetsRoot),
            RequestPath = "/api/v1/assets",
            ContentTypeProvider = footballContentTypes,
            OnPrepareResponse = context =>
            {
                context.Context.Response.Headers["Cache-Control"] = "public,max-age=86400";
                context.Context.Response.Headers["X-Content-Type-Options"] = "nosniff";
            },
        });

        // media files (uploads) - served read-only from the storage folder. A broken/unwritable storage path does not
        // crash startup; /health/ready reports it as unhealthy and /media is simply unavailable until it is fixed.
        var storage = cfg.GetSection("Storage").Get<StorageOptions>() ?? new StorageOptions();
        string? storageRoot = null;
        try
        {
            var fullPath = Path.GetFullPath(storage.Path);
            Directory.CreateDirectory(fullPath);
            storageRoot = fullPath;
        }
        catch (Exception ex) when (ex is IOException or UnauthorizedAccessException or ArgumentException or NotSupportedException)
        {
            app.Logger.LogError(ex, "Storage path {StoragePath} is not usable; /media is disabled and /health/ready will report unhealthy.", storage.Path);
        }
        if (storageRoot != null)
            app.UseStaticFiles(new StaticFileOptions
            {
                FileProvider = new PhysicalFileProvider(storageRoot),
                RequestPath = "/media",
                OnPrepareResponse = c =>
                {
                    c.Context.Response.Headers["Cache-Control"] = "public,max-age=86400";
                    c.Context.Response.Headers["X-Content-Type-Options"] = "nosniff";
                },
            });
        return app;
    }
}
