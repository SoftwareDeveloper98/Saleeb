using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Common.Events;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Points;

namespace Saleeb.Application.Common;

/// <summary>One ledger write: points awards with an idempotency key, or currency lines on the family wallet.</summary>
public interface IWallet
{
    /// <summary>
    /// Appends a points ledger line. When [idempotencyKey] (or a key derived from source type, student and source row)
    /// already exists, the existing line is returned and nothing is written or notified again.
    /// </summary>
    Task<PointsTransaction> AwardPointsAsync(Guid familyId, Guid studentId, int amount, string reason, string sourceType, Guid? sourceId, Guid? issuerId, string? idempotencyKey = null, CancellationToken ct = default, string? reasonEn = null);

    Task<int> PointsBalanceAsync(Guid studentId, Guid? familyId = null, CancellationToken ct = default);

    Task<int> AwardedForSourceAsync(Guid sourceId, string sourceType, CancellationToken ct = default);

    /// <summary>Adds one currency ledger line. Pass [save] false when the caller commits it with an order/refund in one SaveChanges.</summary>
    Task<CurrencyTransaction> RecordCurrencyAsync(Guid familyId, Guid studentId, int amount, string type, Guid? refId, Guid? issuerId, string? note, string? noteEn, Guid? createdBy, bool save, CancellationToken ct = default);
}

public sealed class WalletService : IWallet
{
    private readonly IPointsDbContext _db;
    private readonly IEventPublisher _events;

    public WalletService(IPointsDbContext db, IEventPublisher events)
    {
        _db = db;
        _events = events;
    }

    public async Task<PointsTransaction> AwardPointsAsync(Guid familyId, Guid studentId, int amount, string reason, string sourceType, Guid? sourceId, Guid? issuerId, string? idempotencyKey = null, CancellationToken ct = default, string? reasonEn = null)
    {
        if (amount == 0) throw ApiException.Validation("amount", "Amount must not be zero.");
        var key = string.IsNullOrWhiteSpace(idempotencyKey) ? DefaultKey(studentId, sourceType, sourceId) : idempotencyKey!.Trim();
        var existing = await _db.PointsTransactions.FirstOrDefaultAsync(t => t.IdempotencyKey == key, ct);
        if (existing != null) return existing;
        var tx = new PointsTransaction
        {
            FamilyId = familyId,
            StudentId = studentId,
            Amount = amount,
            Reason = reason,
            ReasonEn = string.IsNullOrWhiteSpace(reasonEn) ? null : reasonEn.Trim(),
            SourceType = sourceType,
            SourceId = sourceId,
            IssuerId = issuerId,
            IdempotencyKey = key,
            CreatedBy = issuerId,
        };
        _db.PointsTransactions.Add(tx);
        try
        {
            await _db.SaveChangesAsync(ct);
        }
        catch (DbUpdateException ex) when (PersistenceErrors.IsUniqueViolation(ex))
        {
            foreach (var entry in _db.ChangeTracker.Entries())
                if (ReferenceEquals(entry.Entity, tx)) entry.State = EntityState.Detached;
            var raced = await _db.PointsTransactions.FirstOrDefaultAsync(t => t.IdempotencyKey == key, ct);
            if (raced != null) return raced;
            throw;
        }
        if (amount > 0) await _events.PublishAsync(new PointsAwardedEvent(familyId, studentId, amount), ct);
        return tx;
    }

    public Task<int> PointsBalanceAsync(Guid studentId, Guid? familyId = null, CancellationToken ct = default)
    {
        var q = _db.PointsTransactions.Where(t => t.StudentId == studentId);
        if (familyId.HasValue) q = q.Where(t => t.FamilyId == familyId.Value);
        return q.SumAsync(t => (int?)t.Amount, ct).ContinueWith(t => t.Result ?? 0, ct);
    }

    public async Task<int> AwardedForSourceAsync(Guid sourceId, string sourceType, CancellationToken ct = default) =>
        await _db.PointsTransactions.Where(t => t.SourceType == sourceType && t.SourceId == sourceId).SumAsync(t => (int?)t.Amount, ct) ?? 0;

    public async Task<CurrencyTransaction> RecordCurrencyAsync(Guid familyId, Guid studentId, int amount, string type, Guid? refId, Guid? issuerId, string? note, string? noteEn, Guid? createdBy, bool save, CancellationToken ct = default)
    {
        var tx = new CurrencyTransaction
        {
            FamilyId = familyId,
            StudentId = studentId,
            Amount = amount,
            Type = type,
            RefId = refId,
            IssuerId = issuerId,
            Note = note,
            NoteEn = noteEn,
            CreatedBy = createdBy,
        };
        _db.CurrencyTransactions.Add(tx);
        if (save) await _db.SaveChangesAsync(ct);
        return tx;
    }

    private static string DefaultKey(Guid studentId, string sourceType, Guid? sourceId)
    {
        // Attendance adjustments are reconciled against the already-awarded sum for the record, so each adjustment line is its own key.
        if (sourceId == null || sourceType == "attendance") return $"auto:{Guid.NewGuid():N}";
        return $"{sourceType}:{studentId:N}:{sourceId.Value:N}";
    }
}
