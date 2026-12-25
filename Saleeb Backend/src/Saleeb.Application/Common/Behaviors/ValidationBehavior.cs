using Saleeb.Application.Common.Messaging;

namespace Saleeb.Application.Common.Behaviors;

public sealed class ValidationBehavior<TRequest, TResponse> : IPipelineBehavior<TRequest, TResponse>
    where TRequest : IRequest<TResponse>
{
    private readonly IEnumerable<IRequestValidator<TRequest>> _validators;

    public ValidationBehavior(IEnumerable<IRequestValidator<TRequest>> validators) => _validators = validators;

    public async Task<TResponse> Handle(TRequest request, RequestHandlerDelegate<TResponse> next, CancellationToken ct)
    {
        Dictionary<string, List<string>>? errors = null;
        foreach (var validator in _validators)
        {
            var failures = await validator.ValidateAsync(request, ct);
            if (failures is null || failures.Count == 0) continue;
            errors ??= new Dictionary<string, List<string>>(StringComparer.Ordinal);
            foreach (var failure in failures)
            {
                if (string.IsNullOrWhiteSpace(failure.Field) || string.IsNullOrWhiteSpace(failure.Message)) continue;
                if (!errors.TryGetValue(failure.Field, out var messages))
                    errors[failure.Field] = messages = new List<string>();
                if (!messages.Contains(failure.Message, StringComparer.Ordinal)) messages.Add(failure.Message);
            }
        }
        if (errors is { Count: > 0 })
        {
            var fieldErrors = errors.ToDictionary(pair => pair.Key, pair => pair.Value.ToArray(), StringComparer.Ordinal);
            var messages = errors.Values.SelectMany(list => list).ToList();
            var message = messages.Count == 1 ? messages[0] : "Validation failed.";
            throw new ApiException(400, "validation", message, fieldErrors);
        }
        return await next(ct);
    }
}
