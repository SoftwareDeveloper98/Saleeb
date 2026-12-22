using Saleeb.Application.Abstractions;

namespace Saleeb.Infrastructure.Services;

public sealed class SystemClock : IClock { public DateTime UtcNow => DateTime.UtcNow; }
