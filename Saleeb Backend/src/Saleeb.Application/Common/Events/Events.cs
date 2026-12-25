using Microsoft.Extensions.DependencyInjection;
using Saleeb.Application.Common.Messaging;

namespace Saleeb.Application.Common.Events;

/// <summary>Marker for an in-process domain event published after the ledger write is persisted.</summary>
public interface IEvent { }

public interface IEventHandler<in TEvent> where TEvent : IEvent
{
    Task HandleAsync(TEvent @event, CancellationToken ct);
}

public interface IEventPublisher
{
    Task PublishAsync<TEvent>(TEvent @event, CancellationToken ct = default) where TEvent : IEvent;
}

public sealed class EventPublisher : IEventPublisher
{
    private readonly IServiceProvider _services;

    public EventPublisher(IServiceProvider services) => _services = services;

    public async Task PublishAsync<TEvent>(TEvent @event, CancellationToken ct = default) where TEvent : IEvent
    {
        foreach (var handler in _services.GetServices<IEventHandler<TEvent>>())
            await handler.HandleAsync(@event, ct);
    }
}

/// <summary>Published after a positive points award was persisted; achievements listen and unlock thresholds.</summary>
public sealed record PointsAwardedEvent(Guid FamilyId, Guid StudentId, int Amount) : IEvent;

/// <summary>Published when a student crosses an achievement threshold; notifications listen.</summary>
public sealed record AchievementUnlockedEvent(Guid FamilyId, Guid StudentId, Guid AchievementId, string TitleAr, string TitleEn) : IEvent;
