using System.Data;
using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Abstractions;

namespace Saleeb.Application.Common.Transactions;

/// <summary>
/// Runs one unit of work with the provider's retrying execution strategy, a clean change tracker on every
/// attempt and a transaction at the requested isolation level. Handlers still call SaveChangesAsync before
/// the transaction commits.
/// </summary>
public sealed class AppTransaction
{
    private readonly ITransactionDbContext _db;

    public AppTransaction(ITransactionDbContext db) => _db = db;

    public Task<TResult> RunAsync<TResult>(IsolationLevel isolation, Func<CancellationToken, Task<TResult>> operation, CancellationToken ct = default)
    {
        ArgumentNullException.ThrowIfNull(operation);
        var strategy = _db.Database.CreateExecutionStrategy();
        return strategy.ExecuteAsync(async () =>
        {
            _db.ChangeTracker.Clear();
            await using var transaction = await _db.Database.BeginTransactionAsync(isolation, ct);
            var result = await operation(ct);
            await transaction.CommitAsync(ct);
            return result;
        });
    }
}
