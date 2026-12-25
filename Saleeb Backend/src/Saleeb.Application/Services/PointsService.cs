using Saleeb.Application.Common;
using Saleeb.Domain;

namespace Saleeb.Application.Services;

/// <summary>Compatibility facade over the shared wallet ledger for use cases not migrated yet.</summary>
public sealed class PointsService : IPointsService
{
    private readonly IWallet _wallet;
    public PointsService(IWallet wallet) => _wallet = wallet;

    public Task<PointsTransaction> AwardAsync(Guid familyId, Guid studentId, int amount, string reason, string sourceType, Guid? sourceId, Guid? issuerId, CancellationToken ct = default, string? reasonEn = null) =>
        _wallet.AwardPointsAsync(familyId, studentId, amount, reason, sourceType, sourceId, issuerId, null, ct, reasonEn);

    public Task<int> BalanceAsync(Guid studentId, Guid? familyId = null, CancellationToken ct = default) =>
        _wallet.PointsBalanceAsync(studentId, familyId, ct);

    public Task<int> AwardedForSourceAsync(Guid sourceId, string sourceType, CancellationToken ct = default) =>
        _wallet.AwardedForSourceAsync(sourceId, sourceType, ct);
}
