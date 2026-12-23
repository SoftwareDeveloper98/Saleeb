using System.Globalization;
using System.IO.Compression;
using System.Text;
using System.Text.Json;
using System.Text.Json.Serialization;
using System.Threading.RateLimiting;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.HttpOverrides;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.ResponseCompression;
using Microsoft.AspNetCore.StaticFiles;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.FileProviders;
using Microsoft.IdentityModel.Tokens;
using Microsoft.OpenApi.Models;
using Saleeb.Api.Common;
using Saleeb.Api.Extensions;
using Saleeb.Application;
using Saleeb.Infrastructure;
using Saleeb.Infrastructure.Persistence;
using Serilog;

var builder = WebApplication.CreateBuilder(args);

// Local runs of the Production environment (launch profile "production-local") read the same user-secrets store as
// Development, so the JWT key and seed passwords never live in the repository. A deployed server never sets this flag.
if (!builder.Environment.IsDevelopment() && builder.Configuration.GetValue("UseUserSecrets", false))
{
    builder.Configuration.AddUserSecrets<Program>(optional: true);
    builder.Configuration.AddEnvironmentVariables();   // environment variables keep the last word, as in Development
}

// --------------------------------------------------------------------------- observability
// Serilog + OpenTelemetry must be registered before Build() so startup logs are captured
// and every request gets a trace id that is reused as `traceId` in error responses.
builder.AddObservability();

var cfg = builder.Configuration;
Saleeb.Api.ProductionDeploymentValidator.Validate(cfg, builder.Environment);

// ---------------------------------------------------------------- database + infrastructure (SQL Server; SQLite only in automated tests) and application services
var provider = cfg["Database:Provider"] ?? "SqlServer";
builder.Services.AddInfrastructure(cfg);
builder.Services.AddApplication();
builder.Services.AddSingleton(new Saleeb.Application.Features.RecoveryOptions(
    cfg.GetValue("Seed:DemoData", false) || builder.Environment.IsDevelopment(),
    builder.Environment.IsDevelopment() || builder.Environment.IsEnvironment("Testing"),
    builder.Environment.IsDevelopment() || builder.Environment.IsEnvironment("Testing")));
builder.Services.AddSingleton(cfg.GetSection("RecoveryDelivery").Get<Saleeb.Application.Services.RecoveryDeliveryOptions>()
    ?? new Saleeb.Application.Services.RecoveryDeliveryOptions());
builder.Services.AddSingleton(cfg.GetSection("PushOutbox").Get<Saleeb.Application.Services.PushOutboxOptions>()
    ?? new Saleeb.Application.Services.PushOutboxOptions());
builder.Services.AddSingleton(new Saleeb.Application.Features.LegalOptions(
    cfg.GetValue("Legal:RequireConsent", false) || builder.Environment.IsProduction(),
    cfg["Legal:Version"] ?? Saleeb.Application.Features.LegalDocuments.CurrentVersion));

// ---------------------------------------------------------------- auth
var jwt = cfg.GetSection("Jwt").Get<JwtOptions>() ?? new JwtOptions();
if (string.IsNullOrWhiteSpace(jwt.SigningKey) || jwt.SigningKey.Length < 32 ||
    jwt.SigningKey.Contains("CHANGE_ME", StringComparison.OrdinalIgnoreCase) ||
    jwt.SigningKey.Contains("example", StringComparison.OrdinalIgnoreCase))
    throw new InvalidOperationException("Jwt:SigningKey must be a non-placeholder secret of at least 32 characters (set environment variable Jwt__SigningKey or use a secret store).");
builder.Services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme).AddJwtBearer(o =>
{
    o.MapInboundClaims = false;
    o.TokenValidationParameters = new TokenValidationParameters
    {
        ValidateIssuer = true, ValidIssuer = jwt.Issuer,
        ValidateAudience = true, ValidAudience = jwt.Audience,
        ValidateIssuerSigningKey = true, IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwt.SigningKey)),
        ValidateLifetime = true, ClockSkew = TimeSpan.FromSeconds(30),
        RoleClaimType = System.Security.Claims.ClaimTypes.Role, NameClaimType = "sub",
    };
    o.Events = new JwtBearerEvents
    {
        // Reject access tokens issued before a password change / deactivation (credential version) without a DB hit on the happy path being avoidable.
        OnTokenValidated = async ctx =>
        {
            var sub = ctx.Principal?.FindFirst("sub")?.Value; var cv = ctx.Principal?.FindFirst("cv")?.Value;
            if (!Guid.TryParse(sub, out var id)) { ctx.Fail("bad subject"); return; }
            var state = ctx.HttpContext.RequestServices.GetRequiredService<IAuthStateCache>();
            if (!await state.IsTokenValidAsync(id, cv, ctx.HttpContext.RequestAborted)) ctx.Fail("token revoked");
        },
        // Every 401/403 uses the same RFC 7807 envelope as ApiException (code + errors + traceId).
        OnChallenge = async ctx =>
        {
            var (code, title, www) = JwtProblem.Describe(ctx.AuthenticateFailure);
            ctx.HandleResponse();
            await ProblemResponse.WriteAsync(ctx.HttpContext, StatusCodes.Status401Unauthorized, code, title, configureHeaders: r => r.Headers.WWWAuthenticate = www);
        },
        OnForbidden = async ctx =>
        {
            await ProblemResponse.WriteAsync(ctx.HttpContext, StatusCodes.Status403Forbidden, "forbidden", "You are not allowed to perform this action.");
        }
    };
});
builder.Services.AddAuthorization();
builder.Services.AddHttpContextAccessor();
builder.Services.AddHostedService<Saleeb.Api.Features.HotNotificationWorker>();
builder.Services.AddHostedService<Saleeb.Api.Features.BirthdayNotificationsWorker>();
builder.Services.AddHostedService<Saleeb.Api.Features.FootballResultsWorker>();
builder.Services.AddHostedService<Saleeb.Api.Features.PushOutboxWorker>();
builder.Services.AddScoped<ICurrentUser, HttpCurrentUser>();

// ---------------------------------------------------------------- MVC / JSON (camelCase, enums as camelCase strings, ISO-8601 UTC dates)
builder.Services.AddControllers()
    .ConfigureApiBehaviorOptions(o => o.InvalidModelStateResponseFactory = ValidationFormat.Factory)
    .AddJsonOptions(o =>
    {
        o.JsonSerializerOptions.PropertyNamingPolicy = JsonNamingPolicy.CamelCase;
        o.JsonSerializerOptions.DictionaryKeyPolicy = JsonNamingPolicy.CamelCase;
        o.JsonSerializerOptions.DefaultIgnoreCondition = JsonIgnoreCondition.Never;
        o.JsonSerializerOptions.Converters.Add(new JsonStringEnumConverter(JsonNamingPolicy.CamelCase));
        o.JsonSerializerOptions.Converters.Add(new UtcDateTimeConverter());
    });

// ---------------------------------------------------------------- CORS (per environment)
var origins = cfg.GetSection("Cors:AllowedOrigins").Get<string[]>() ?? Array.Empty<string>();
builder.Services.AddCors(o => o.AddDefaultPolicy(p =>
{
    if (origins.Length > 0) p.WithOrigins(origins).AllowAnyHeader().AllowAnyMethod().WithExposedHeaders("X-Total-Count", ProblemResponse.CorrelationHeader, "Retry-After");
}));

// ---------------------------------------------------------------- rate limiting (login, refresh, register, spin-like writes)
builder.Services.AddRateLimiter(o =>
{
    o.RejectionStatusCode = 429;
    o.OnRejected = async (ctx, _) =>
    {
        var retryAfter = ctx.Lease.TryGetMetadata(MetadataName.RetryAfter, out var window)
            ? Math.Max(1, (int)Math.Ceiling(window.TotalSeconds))
            : 60;
        await ProblemResponse.WriteAsync(ctx.HttpContext, StatusCodes.Status429TooManyRequests, "rate_limited", "Too many requests. Please try again later.",
            configureHeaders: r => r.Headers["Retry-After"] = retryAfter.ToString(CultureInfo.InvariantCulture));
    };
    o.AddPolicy("auth", ctx => RateLimitPartition.GetFixedWindowLimiter("ip:" + (ctx.Connection.RemoteIpAddress?.ToString() ?? "unknown"), _ => new FixedWindowRateLimiterOptions { PermitLimit = cfg.GetValue("RateLimit:AuthPerMinute", 20), Window = TimeSpan.FromMinutes(1) }));
    o.AddPolicy("write", ctx =>
    {
        // Authenticated writes are limited per account so several members behind one church/NAT IP
        // do not exhaust each other's budget; anonymous traffic still partitions by client IP.
        var sub = ctx.User.FindFirst("sub")?.Value;
        var key = !string.IsNullOrEmpty(sub) ? "user:" + sub : "ip:" + (ctx.Connection.RemoteIpAddress?.ToString() ?? "unknown");
        return RateLimitPartition.GetFixedWindowLimiter(key, _ => new FixedWindowRateLimiterOptions { PermitLimit = cfg.GetValue("RateLimit:WritePerMinute", 120), Window = TimeSpan.FromMinutes(1) });
    });
});

// ---------------------------------------------------------------- Swagger
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen(o =>
{
    o.SwaggerDoc("v1", new OpenApiInfo { Title = "Osrety API", Version = "v1", Description = "Backend for the Osrety (أسرتي) Flutter application. All lists are paginated server-side. Errors use RFC 7807 with `code`, `errors` and `traceId`." });
    o.AddSecurityDefinition("Bearer", new OpenApiSecurityScheme { Type = SecuritySchemeType.Http, Scheme = "bearer", BearerFormat = "JWT", Description = "Paste the access token (no 'Bearer ' prefix)." });
    o.OperationFilter<Saleeb.Api.Common.BearerOperationFilter>();
    var xml = Path.Combine(AppContext.BaseDirectory, "Saleeb.Api.xml");
    if (File.Exists(xml)) o.IncludeXmlComments(xml, true);
    var appXml = Path.Combine(AppContext.BaseDirectory, "Saleeb.Application.xml");   // DTO summaries now live in the Application project
    if (File.Exists(appXml)) o.IncludeXmlComments(appXml, true);
    // Schema ids stay exactly what they were before the DTOs moved to the Application project (keeps generated clients / docs stable).
    o.CustomSchemaIds(t => t.FullName!.Replace("Saleeb.Application.Features.", "Features.").Replace("Saleeb.Api.", "").Replace(", Saleeb.Application,", ", Saleeb.Api,").Replace("+", "."));
    o.SupportNonNullableReferenceTypes();
});

builder.Services.AddHealthChecks()
    .AddDbContextCheck<AppDbContext>("database", tags: new[] { "ready" })
    .AddCheck<StorageWritableHealthCheck>("storage", tags: new[] { "ready" });
// Compress JSON API payloads to reduce transfer time/bandwidth on mobile connections.
builder.Services.AddResponseCompression(o =>
{
    o.EnableForHttps = true;
    o.Providers.Add<BrotliCompressionProvider>();
    o.Providers.Add<GzipCompressionProvider>();
});
builder.Services.Configure<BrotliCompressionProviderOptions>(o => o.Level = CompressionLevel.Fastest);
builder.Services.Configure<GzipCompressionProviderOptions>(o => o.Level = CompressionLevel.Fastest);
// Only configured reverse proxies/networks (plus loopback) may supply X-Forwarded-*; trusting arbitrary
// headers would let clients spoof IPs and bypass IP-based rate limits or HTTPS assumptions.
var reverseProxy = cfg.GetSection("ReverseProxy");
builder.Services.Configure<ForwardedHeadersOptions>(o =>
{
    o.ForwardedHeaders = ForwardedHeaders.XForwardedFor | ForwardedHeaders.XForwardedProto;
    o.ForwardLimit = Math.Clamp(reverseProxy.GetValue("ForwardLimit", 1), 1, 5);
    foreach (var raw in reverseProxy.GetSection("KnownProxies").Get<string[]>() ?? Array.Empty<string>())
        if (System.Net.IPAddress.TryParse(raw.Trim(), out var ip)) o.KnownProxies.Add(ip);
    foreach (var raw in reverseProxy.GetSection("KnownNetworks").Get<string[]>() ?? Array.Empty<string>())
        if (TryParseCidr(raw.Trim(), out var net)) o.KnownIPNetworks.Add(net);
});

var app = builder.Build();

app.UseForwardedHeaders();
app.UseMiddleware<CorrelationIdMiddleware>();
app.UseMiddleware<SecurityHeadersMiddleware>();
// Request logging wraps the exception boundary so expected 4xx problem responses are logged
// with their final status instead of being reported as unhandled 500 errors.
if (!app.Environment.IsDevelopment() && cfg.GetValue("Https:Redirect", true)) { app.UseHsts(); app.UseHttpsRedirection(); }
// Health probes, uploaded media, and static logo GETs would otherwise dominate request logs.
app.UseWhen(ctx => !ctx.Request.Path.StartsWithSegments("/health") &&
                   !ctx.Request.Path.StartsWithSegments("/media") &&
                   !ctx.Request.Path.StartsWithSegments("/api/v1/assets"),
    branch => branch.UseSerilogRequestLogging());
app.UseMiddleware<ExceptionMiddleware>();
app.UseResponseCompression();
app.UseCors();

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

// media files (uploads) – served read-only from the storage folder. A broken/unwritable storage path does not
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

app.UseAuthentication();
// Rate limiting runs after authentication so the `write` policy can partition by authenticated
// account, and before authorization so anonymous requests are throttled too.
app.UseRateLimiter();
app.UseAuthorization();

if (cfg.GetValue("Swagger:Enabled", true))
{
    app.UseSwagger();
    app.UseSwaggerUI(o => { o.SwaggerEndpoint("/swagger/v1/swagger.json", "Osrety API v1"); o.DocumentTitle = "Osrety API"; });
}

app.MapControllers();
app.MapHealthChecks("/health/live", new() { Predicate = _ => false });
app.MapHealthChecks("/health/ready", new() { Predicate = r => r.Tags.Contains("ready") });
app.MapGet("/", () => Results.Redirect("/swagger")).ExcludeFromDescription();

await app.Services.InitializeDatabaseAsync(cfg, app.Logger);

app.Run();

// Accepts both a bare address and CIDR notation for trusted reverse-proxy networks.
static bool TryParseCidr(string raw, out System.Net.IPNetwork network)
{
    network = default;
    if (string.IsNullOrWhiteSpace(raw)) return false;
    var slash = raw.IndexOf('/');
    var addressPart = slash < 0 ? raw : raw[..slash];
    if (!System.Net.IPAddress.TryParse(addressPart, out var addr)) return false;
    var maxPrefix = addr.AddressFamily == System.Net.Sockets.AddressFamily.InterNetworkV6 ? 128 : 32;
    var prefix = maxPrefix;
    if (slash == raw.Length - 1) return false;
    if (slash >= 0 && (!int.TryParse(raw[(slash + 1)..], out prefix) || prefix < 0 || prefix > maxPrefix)) return false;
    network = new System.Net.IPNetwork(addr, prefix);
    return true;
}

public partial class Program { }
