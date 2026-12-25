using Saleeb.Application.Common.Messaging;

namespace Saleeb.Application.Common.Behaviors;

public sealed class AuthorizationBehavior<TRequest, TResponse> : IPipelineBehavior<TRequest, TResponse>
    where TRequest : IRequest<TResponse>
{
    private readonly IEnumerable<IRequestAuthorizer<TRequest>> _authorizers;

    public AuthorizationBehavior(IEnumerable<IRequestAuthorizer<TRequest>> authorizers) => _authorizers = authorizers;

    public async Task<TResponse> Handle(TRequest request, RequestHandlerDelegate<TResponse> next, CancellationToken ct)
    {
        foreach (var authorizer in _authorizers)
            await authorizer.AuthorizeAsync(request, ct);
        return await next(ct);
    }
}
