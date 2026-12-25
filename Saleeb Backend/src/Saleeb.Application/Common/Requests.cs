using System.ComponentModel.DataAnnotations;

namespace Saleeb.Application.Common;

// Shared correction request for the shop currency ledger and the gamification points ledger.
public sealed record ReverseRequest([Required, StringLength(300, MinimumLength = 1)] string Reason, [StringLength(300)] string? ReasonEn = null);
