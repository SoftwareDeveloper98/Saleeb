using System.Data;

namespace Saleeb.Application.Common.Messaging;

/// <summary>
/// Marks a request whose handler runs inside one database transaction with the provider's retrying
/// execution strategy and a clean change tracker on every attempt.
/// </summary>
public interface ITransactional
{
    /// <summary>Isolation level for the request transaction; defaults to read committed.</summary>
    IsolationLevel Isolation => IsolationLevel.ReadCommitted;
}

/// <summary>One field-level validation failure; field keys must match the existing API error contract.</summary>
public sealed record RequestValidationError(string Field, string Message);

/// <summary>Runs before the handler inside the pipeline; return field-level failures for 400 validation responses.</summary>
public interface IRequestValidator<in TRequest>
{
    Task<IReadOnlyList<RequestValidationError>> ValidateAsync(TRequest request, CancellationToken ct);
}

/// <summary>
/// Runs before validation and the handler. Use IAccessService so out-of-scope families remain 404 rather than 403.
/// </summary>
public interface IRequestAuthorizer<in TRequest>
{
    Task AuthorizeAsync(TRequest request, CancellationToken ct);
}
