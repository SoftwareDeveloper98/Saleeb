using System.Reflection;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.DependencyInjection.Extensions;
using Saleeb.Application.Common.Behaviors;
using Saleeb.Application.Common.Events;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Common.Transactions;

namespace Saleeb.Application;

public static class MessagingRegistration
{
    /// <summary>
    /// Registers request handlers, validators, authorizers and the ordered pipeline behaviors.
    /// The pipeline order is logging, authorization, validation, transaction, handler.
    /// </summary>
    public static IServiceCollection AddMessaging(this IServiceCollection services, params Assembly[] assemblies)
    {
        ArgumentNullException.ThrowIfNull(services);
        var scanAssemblies = assemblies.Length == 0 ? [typeof(IMessenger).Assembly] : assemblies;

        services.TryAddScoped<AppTransaction>();
        services.TryAddScoped<IEventPublisher, EventPublisher>();
        services.TryAddScoped<IMessenger, Messenger>();
        services.TryAddEnumerable(ServiceDescriptor.Scoped(typeof(IPipelineBehavior<,>), typeof(LoggingBehavior<,>)));
        services.TryAddEnumerable(ServiceDescriptor.Scoped(typeof(IPipelineBehavior<,>), typeof(AuthorizationBehavior<,>)));
        services.TryAddEnumerable(ServiceDescriptor.Scoped(typeof(IPipelineBehavior<,>), typeof(ValidationBehavior<,>)));
        services.TryAddEnumerable(ServiceDescriptor.Scoped(typeof(IPipelineBehavior<,>), typeof(TransactionBehavior<,>)));

        foreach (var assembly in scanAssemblies)
            RegisterHandlers(services, assembly);
        return services;
    }

    private static void RegisterHandlers(IServiceCollection services, Assembly assembly)
    {
        foreach (var type in assembly.DefinedTypes)
        {
            if (type.IsAbstract || type.IsInterface || type.IsGenericTypeDefinition) continue;
            foreach (var contract in type.ImplementedInterfaces)
            {
                if (!contract.IsGenericType) continue;
                var definition = contract.GetGenericTypeDefinition();
                if (definition == typeof(IRequestHandler<,>) || definition == typeof(ICommandHandler<,>) || definition == typeof(IQueryHandler<,>)
                    || definition == typeof(IRequestValidator<>) || definition == typeof(IRequestAuthorizer<>)
                    || definition == typeof(IEventHandler<>))
                    services.TryAddEnumerable(ServiceDescriptor.Scoped(contract, type));
            }
        }
    }
}
