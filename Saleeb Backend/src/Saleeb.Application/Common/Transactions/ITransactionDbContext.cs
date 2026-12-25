using Microsoft.EntityFrameworkCore.ChangeTracking;
using Microsoft.EntityFrameworkCore.Infrastructure;

namespace Saleeb.Application.Abstractions;

/// <summary>Minimal persistence surface needed to wrap a handler in a database transaction.</summary>
public interface ITransactionDbContext
{
    DatabaseFacade Database { get; }
    ChangeTracker ChangeTracker { get; }
}
