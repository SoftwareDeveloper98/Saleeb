using System.IO.Compression;
using Microsoft.AspNetCore.ResponseCompression;

namespace Saleeb.Api.Composition;

/// <summary>Enables fast Brotli/Gzip compression for HTTPS API payloads.</summary>
public static class ResponseCompressionComposition
{
    public static WebApplicationBuilder AddSaleebResponseCompression(this WebApplicationBuilder builder)
    {
        // Compress JSON API payloads to reduce transfer time/bandwidth on mobile connections.
        builder.Services.AddResponseCompression(o =>
        {
            o.EnableForHttps = true;
            o.Providers.Add<BrotliCompressionProvider>();
            o.Providers.Add<GzipCompressionProvider>();
        });
        builder.Services.Configure<BrotliCompressionProviderOptions>(o => o.Level = CompressionLevel.Fastest);
        builder.Services.Configure<GzipCompressionProviderOptions>(o => o.Level = CompressionLevel.Fastest);
        return builder;
    }
}
