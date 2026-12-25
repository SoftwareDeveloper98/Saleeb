using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Common.Transactions;

namespace Saleeb.Application.Common.Behaviors;

public sealed class TransactionBehavior<TRequest, TResponse> : IPipelineBehavior<TRequest, TResponse>
    where TRequest : IRequest<TResponse>
{
    private readonly AppTransaction _transaction;

    public TransactionBehavior(AppTransaction transaction) => _transaction = transaction;

    public Task<TResponse> Handle(TRequest request, RequestHandlerDelegate<TResponse> next, CancellationToken ct)
    {
        if (request is not ITransactional transactional)
            return next(ct);
        return _transaction.RunAsync(transactional.Isolation, token => next(token), ct);
    }
}
