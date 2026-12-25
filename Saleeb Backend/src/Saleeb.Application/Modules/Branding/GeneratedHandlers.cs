using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Branding;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Caching.Memory;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;
using Saleeb.Application.Modules.Branding;

namespace Saleeb.Application.Modules.Branding;

public sealed record BrandingGetAsyncRequest : IRequest<BrandingState>;
public sealed class BrandingGetAsyncHandler(BrandingOperations ops) : IRequestHandler<BrandingGetAsyncRequest, BrandingState>
{
    public Task<BrandingState> Handle(BrandingGetAsyncRequest request, CancellationToken ct) => ops.GetAsync(ct);
}

public sealed record BrandingSaveAsyncRequest(string name, string subtitle) : IRequest<BrandingState>;
public sealed class BrandingSaveAsyncHandler(BrandingOperations ops) : IRequestHandler<BrandingSaveAsyncRequest, BrandingState>
{
    public Task<BrandingState> Handle(BrandingSaveAsyncRequest request, CancellationToken ct) => ops.SaveAsync(request.name, request.subtitle, ct);
}

public sealed record BrandingSetLogoAsyncRequest(string fileName, byte[] bytes) : IRequest<BrandingState>;
public sealed class BrandingSetLogoAsyncHandler(BrandingOperations ops) : IRequestHandler<BrandingSetLogoAsyncRequest, BrandingState>
{
    public Task<BrandingState> Handle(BrandingSetLogoAsyncRequest request, CancellationToken ct) => ops.SetLogoAsync(request.fileName, request.bytes, ct);
}

public sealed record BrandingResetAsyncRequest : IRequest<BrandingState>;
public sealed class BrandingResetAsyncHandler(BrandingOperations ops) : IRequestHandler<BrandingResetAsyncRequest, BrandingState>
{
    public Task<BrandingState> Handle(BrandingResetAsyncRequest request, CancellationToken ct) => ops.ResetAsync(ct);
}
