using System.Collections.Concurrent;
using System.Reflection;
using System.Runtime.ExceptionServices;
using Microsoft.Extensions.DependencyInjection;

namespace Saleeb.Application.Common.Messaging;

/// <summary>Marker for a request handled through the in-process messaging pipeline.</summary>
public interface IRequest<TResponse> { }

/// <summary>Marker for a state-changing request.</summary>
public interface ICommand<TResponse> : IRequest<TResponse> { }

/// <summary>Marker for a read-only request.</summary>
public interface IQuery<TResponse> : IRequest<TResponse> { }

public interface IRequestHandler<in TRequest, TResponse> where TRequest : IRequest<TResponse>
{
    Task<TResponse> Handle(TRequest request, CancellationToken ct);
}

public interface ICommandHandler<in TCommand, TResponse> : IRequestHandler<TCommand, TResponse> where TCommand : ICommand<TResponse> { }

public interface IQueryHandler<in TQuery, TResponse> : IRequestHandler<TQuery, TResponse> where TQuery : IQuery<TResponse> { }

public delegate Task<TResponse> RequestHandlerDelegate<TResponse>(CancellationToken ct);

public interface IPipelineBehavior<in TRequest, TResponse> where TRequest : IRequest<TResponse>
{
    Task<TResponse> Handle(TRequest request, RequestHandlerDelegate<TResponse> next, CancellationToken ct);
}

public interface IMessenger
{
    Task<TResponse> Send<TResponse>(IRequest<TResponse> request, CancellationToken ct = default);
}

/// <summary>
/// Dispatches a request through the registered pipeline behaviors (logging, authorization, validation,
/// transaction) and then to its single handler. Pipeline exceptions are not wrapped.
/// </summary>
public sealed class Messenger : IMessenger
{
    private static readonly ConcurrentDictionary<(Type Request, Type Response), MethodInfo> SendMethods = new();
    private static readonly MethodInfo SendCoreMethod = typeof(Messenger).GetMethod(nameof(SendCore), BindingFlags.NonPublic | BindingFlags.Instance)
        ?? throw new InvalidOperationException("Messenger dispatcher method was not found.");
    private readonly IServiceProvider _services;

    public Messenger(IServiceProvider services) => _services = services;

    public Task<TResponse> Send<TResponse>(IRequest<TResponse> request, CancellationToken ct = default)
    {
        ArgumentNullException.ThrowIfNull(request);
        var method = SendMethods.GetOrAdd((request.GetType(), typeof(TResponse)),
            static key => SendCoreMethod.MakeGenericMethod(key.Request, key.Response));
        try
        {
            return (Task<TResponse>)method.Invoke(this, [request, ct])!;
        }
        catch (TargetInvocationException ex) when (ex.InnerException is not null)
        {
            ExceptionDispatchInfo.Capture(ex.InnerException).Throw();
            throw;
        }
    }

    private Task<TResponse> SendCore<TRequest, TResponse>(IRequest<TResponse> request, CancellationToken ct)
        where TRequest : IRequest<TResponse>
    {
        var typed = (TRequest)request;
        var handler = _services.GetRequiredService<IRequestHandler<TRequest, TResponse>>();
        RequestHandlerDelegate<TResponse> pipeline = token => handler.Handle(typed, token);
        var behaviors = _services.GetServices<IPipelineBehavior<TRequest, TResponse>>();
        foreach (var behavior in behaviors.Reverse())
        {
            var next = pipeline;
            pipeline = token => behavior.Handle(typed, next, token);
        }
        return pipeline(ct);
    }
}
