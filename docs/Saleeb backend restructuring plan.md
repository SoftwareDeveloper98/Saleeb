# Saleeb backend restructuring plan

Prepared for Geo · 24 December 2026 · based on commit b9552d4 of SoftwareDeveloper98/Saleeb

## Summary

Keep the four-project solution and restructure inside it: a modular monolith, one folder per module, one handler per use case. No rewrite. Fix the concurrency bugs first, then move one module per pull request while routes and JSON stay exactly as the Flutter app expects.

These findings come from reading the code. I did not build or run it, so reproduce each bug with a failing test before fixing it.

## Where the code stands

Worth keeping: the dependency direction enforced by NetArchTest, RFC 7807 errors, the push outbox, worker leases, idempotent purchases, a CI job against SQL Server and about 235 tests.

| Measure | Today |
| --- | --- |
| Controllers / routed actions | 38 / about 436 |
| DbSets on the single `IAppDbContext` | 90 |
| Application layer | 94 files, about 14,000 lines |
| Lines over 200 characters (Application) | 438, longest 1,483 |
| Status string literals compared or assigned | about 240 |
| Direct `DateTime.UtcNow` calls (Application) | 65 |

`docs/Architecture_and_Audit.md` already records the direct EF use, public setters and string statuses. This plan covers those and adds problems that file does not list.

## Phase 0: fix correctness first

1. **Double refund.** `SetOrderStatus` and `CancelMine` check the status before the transaction, `ShopOrder` has no concurrency token and refunds have no unique index. A student cancelling while a servant rejects can refund and restock twice.
2. **Retry duplicates.** SQL Server retries are on (`EnableRetryOnFailure(3)`), but those two transaction blocks do not clear the change tracker. A retried attempt can insert the refund twice. `Purchase` already handles this correctly. Audit the other execution-strategy blocks too.
3. **Attendance and points are not atomic.** The record is saved, then points are saved separately. If the second save fails, a rescan returns `duplicate_attendance` and the points stay missing. Two parallel manual marks can also award twice. Use one transaction that writes the record row first, so the second writer waits.
4. **Refresh token rotation race.** `RefreshToken` has no concurrency token, so two parallel calls can both succeed. Revoke with a conditional update (`WHERE RevokedAt IS NULL`) and continue only if one row changed. The loser gets a 401 without revoking the whole token family. The Flutter refresh handler is already single-flight.
5. **Login lockout counter.** `FailedLogins++` is a read-then-write, so parallel guesses are undercounted. Increment it in the database.
6. **Lost permission edits.** The permission workspace is one JSON row in `AppSettings` with no concurrency token. Two admins saving together can silently drop a change, including a revoke. Add a `rowversion` and return 409. Also move its audit trail, now capped at 500 entries, into `AuditLogs`.

The core of the fix for items 1 and 2 (apply the same shape to `CancelMine`):

```csharp
var expected = order.Status;              // the status you validated
await strategy.ExecuteAsync(async () =>
{
    _db.ChangeTracker.Clear();            // every attempt starts clean
    await using var tx = await _db.Database.BeginTransactionAsync(ct);
    var changed = await _db.ShopOrders
        .Where(x => x.Id == orderId && x.Status == expected)
        .ExecuteUpdateAsync(u => u.SetProperty(x => x.Status, r.Status), ct);
    if (changed == 0)
        throw ApiException.Conflict("The order changed. Reload it.", "invalid_transition");
    // set Note, UpdatedAt, UpdatedBy (ExecuteUpdate skips Stamp),
    // then add refund + restock + audit, SaveChanges
    await tx.CommitAsync(ct);
});
```

Before adding a filtered unique index on refunds, check for existing duplicates:

```sql
SELECT RefId, COUNT(*) FROM CurrencyTransactions
WHERE Type = 'refund' AND IsDeleted = 0
GROUP BY RefId HAVING COUNT(*) > 1;
```

Add the safety net in the same phase:

- Write the concurrency tests in the SQL Server CI job, because SQLite cannot prove `rowversion` or locking behavior.
- Fail CI when the generated OpenAPI document differs from `docs/swagger.json`.
- Add `dotnet ef migrations has-pending-model-changes` to CI. Several migrations have no Designer file, so snapshot drift is worth guarding.
- Add `Directory.Build.props` and `Directory.Packages.props`, turn on analyzers, and record a coverage baseline.
- Run `dotnet format` and break up the long lines in one formatting-only commit, listed in `.git-blame-ignore-revs`.

**Done when:** each bug has a test that failed before its fix and passes now, and CI blocks contract changes.

## Target structure

```text
Saleeb.Domain/
  Common/            Entity, IDomainEvent, DomainException
  Attendance/  Shop/  Gamification/  Identity/  Organisation/ ...
Saleeb.Application/
  Common/            Messaging, Behaviors, Abstractions, Paging
  Modules/
    Attendance/
      Contracts/             what other modules may use
      Commands/ScanStudent/  Command, Handler, Validator
      Queries/GetSessions/   Query, Handler, Dto
      IAttendanceDbContext.cs
    Shop/  Gamification/  Identity/  Organisation/
    Community/  Content/  Scripture/  Notifications/
Saleeb.Infrastructure/
  Persistence/Configurations/<Module>/
  Security/  Push/  Storage/  Football/
Saleeb.Api/
  Controllers/<Module>/   thin: map request, send, map result
  Workers/
  Composition/            one registration extension per concern
```

- One database and one deployable. `AppDbContext` implements every module’s narrow context interface.
- A module reaches another only through its `Contracts` folder or a domain event. NetArchTest enforces this.

## SOLID: what to change

| Principle | Where it hurts today | Change |
| --- | --- | --- |
| Single responsibility | `AuthService` handles login, registration, lookups, QR and passwords. `PermissionWorkspace.cs` mixes DTOs, storage, normalization and seeding. | One handler per use case. Separate store, normalizer and seeder. |
| Open/closed | Permission precedence is one long `if` chain. `PointsService` hard-wires achievements. | Ordered rule objects. Achievements react to a `PointsAwarded` event. |
| Liskov substitution | No significant violation found. | Keep hierarchies shallow and drop the helper base class `ServiceBase` as modules move. |
| Interface segregation | `IAppDbContext` exposes 90 sets. `IWheelService` and `ITourService` have about 20 methods each. `IAccessService` mixes identity, permissions and scoping. | Module contexts, one handler per operation, and `ICurrentScope`, `IPermissionEvaluator`, `IStudentScope`. |
| Dependency inversion | 65 clock calls bypass `IClock`. `Notifier` resolves it from `IServiceProvider`. Some controllers query the context directly. | Inject `TimeProvider` or `IClock`, ban `DateTime.UtcNow` with BannedApiAnalyzers, and move queries into handlers. |

## Design patterns: where each earns its place

| Pattern | Apply to | Replaces |
| --- | --- | --- |
| CQRS | Every module | Large feature services |
| Pipeline behaviors | Logging, authorization, validation, transactions | Repeated guard and transaction code |
| Aggregate with a state table | Order and attendance session status | String checks spread across services |
| Chain of responsibility | Permission evaluation | `HoldsAsync` |
| Strategy | Offer pricing, attendance points, registration path | Branches inside services |
| Domain events | Points, achievements, order reversal, notifications | Direct service-to-service calls |
| Factory | Student registration (user, membership, class, consents) | A method of about 130 lines |
| Options with `ValidateOnStart` | JWT, storage, outbox, legal | Manual configuration reads in `Program.cs` |

Keep the adapters you already have (`IPushSender`, `IFileStorage`, `IFootballResultsProvider`) and the outbox. Skip generic repositories, event sourcing and microservices. Add a repository only where an aggregate has invariants to protect. Queries can project straight from EF.

### Commands and the pipeline

MediatR fits your usual CQRS style. Since version 13 it has been [dual-licensed](https://dariusz-wozniak.github.io/fossed/library/mediatr), with a free Community edition for non-profits and companies under $5M revenue. Confirm Saleeb qualifies and register the key. If you would rather avoid that, a small `ICommandHandler<,>` interface with DI decorators does the same job.

Pipeline order: logging, authorization, validation, transaction, handler.

```csharp
public sealed class TransactionBehavior<TRequest, TResponse>(AppTransaction tx)
    : IPipelineBehavior<TRequest, TResponse> where TRequest : ITransactional
{
    public Task<TResponse> Handle(TRequest request,
        RequestHandlerDelegate<TResponse> next, CancellationToken ct) =>
        // AppTransaction: execution strategy, ChangeTracker.Clear,
        // begin at request.Isolation, run, commit
        tx.RunAsync(request.Isolation, () => next(), ct);
}
```

The authorization behavior must keep today’s rule that an out-of-scope family returns 404, not 403. Validators must keep the same error field keys.

### Order aggregate

```csharp
public void TransitionTo(OrderStatus next)
{
    if (!Allowed.TryGetValue(Status, out var targets) || !targets.Contains(next))
        throw new DomainException("invalid_transition");

    Status = next;
    if (next.ReturnsMoneyAndStock())
        Raise(new OrderReversed(Id, FamilyId, StudentId, ProductId, OfferId, Qty, Total));
}
```

The `OrderReversed` handler writes the refund and restocks inside the same transaction. Notifications leave through the outbox. Map the enums to the current lowercase strings with a value converter, so no data migration is needed.

### Permission rules

```csharp
public enum Decision { Allow, Deny, Next }

public interface IPermissionRule { Decision Evaluate(PermissionContext c); }

public sealed class RoleDenyRule : IPermissionRule
{
    public Decision Evaluate(PermissionContext c) =>
        c.RoleEffect == Effect.Deny &&
        !(c.UserEffect == Effect.Allow && !c.IsDelegated)
            ? Decision.Deny : Decision.Next;
}
```

Keep the admin shortcut in front of the chain. Then preserve this order: student rules, family reach, family policy, view-gate deny, user deny, role deny, explicit allow, role default. Resolve delegation validity while building the context. Before touching `HoldsAsync`, write a table-driven test over roles, user grants, role grants, delegation and family policy, and require identical results from old and new code.

## Restructuring phases

### Phase 1: foundations, no behavior change

- Split `Program.cs` into registration extensions and keep `ProductionDeploymentValidator`.
- Move EF mapping into one `IEntityTypeConfiguration` per entity and split `Entities.cs` by module.
- Add the messaging interfaces and pipeline behaviors.
- Add architecture tests for module boundaries.
- Decide the church-management question below.

### Phase 2: pilot on Attendance

It is small, clearly bounded and already has a known bug. Characterize current responses, move each operation to a handler, move the status and points rules into the domain, then delete `AttendanceService`. Use the result as the template for the other modules.

### Phase 3: shop, points and wheel

These hold balances, so they benefit most from aggregates. Put ledger writes behind one wallet abstraction, give every award an idempotency key, and publish achievements through events.

### Phase 4: identity and permissions

Split `AuthService` by use case, with registration as validator plus factory. Introduce the rule chain and split `AccessService`. This is the riskiest phase, so do it after the pattern is proven.

### Phase 5: the rest

Move Organisation, Community, Content, Scripture and Notifications. Then delete `IAppDbContext` and `ServiceBase`.

### Phase 6: before running more than one instance

- The permission cache is per instance for 5 minutes, and the sign-in state cache for 30 seconds. Use a shared cache or invalidation, or a revoke can lag.
- Rate limits are also per instance. Enforce them at the proxy or in a shared store.
- Uploads are on local disk. Add an object storage implementation of `IFileStorage`.
- Load test scanning, login and purchase, then add indexes from measured query plans.

## Duplicate church-management model

The solution has two organisation models: `Stage` / `Group` / `User`, and a merged `Grade` / `ChurchClass` / `Student` / `Servant` / `Guardian` set. I found no calls to `/church-management` in the Flutter app or its tests.

My recommendation is to make `Stage` / `Group` / `User` the single source of truth. Freeze the second model, carry over anything you need (guardians, private information), then remove it. First check production data and any other client that may call those routes.

## Priority

Score = (impact + risk) × (6 − effort), each from 1 to 5. These are my judgment calls.

| Item | Impact | Risk | Effort | Score |
| --- | --- | --- | --- | --- |
| Refund race and retry duplicates | 4 | 5 | 2 | 36 |
| Refresh and lockout races | 2 | 4 | 1 | 30 |
| Lost permission edits | 2 | 4 | 1 | 30 |
| CI contract and migration checks | 3 | 3 | 1 | 30 |
| Attendance atomicity | 3 | 4 | 2 | 28 |
| Formatting and analyzers | 4 | 1 | 1 | 25 |
| Duplicate organisation model | 4 | 3 | 3 | 21 |
| String statuses to enums | 3 | 3 | 3 | 18 |
| Permission rule chain | 4 | 4 | 4 | 16 |
| Narrow module contexts | 3 | 2 | 3 | 15 |
| Feature services to handlers | 5 | 3 | 5 | 8 |

The low score for the handler migration reflects its size. It is still the backbone of the restructure, so run it steadily through Phases 2 to 5.

## Definition of done for each module

- Characterization tests were written before the move and still pass.
- Routes, status codes, headers and JSON are unchanged.
- Controllers only map and send. No EF in the Api project for that module.
- The old service and its interface are deleted in the same pull request.
- No new cross-module references outside `Contracts`.

## Decisions for you

1. MediatR Community license, or your own small interfaces?
2. Does anything besides the Flutter app use church-management?
3. Will launch run on one API instance or several?
