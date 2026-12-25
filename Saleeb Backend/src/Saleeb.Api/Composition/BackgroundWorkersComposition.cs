namespace Saleeb.Api.Composition;

/// <summary>Registers background workers hosted by the API process.</summary>
public static class BackgroundWorkersComposition
{
    public static WebApplicationBuilder AddSaleebBackgroundWorkers(this WebApplicationBuilder builder)
    {
        builder.Services.AddHostedService<Saleeb.Api.Features.HotNotificationWorker>();
        builder.Services.AddHostedService<Saleeb.Api.Features.BirthdayNotificationsWorker>();
        builder.Services.AddHostedService<Saleeb.Api.Features.FootballResultsWorker>();
        builder.Services.AddHostedService<Saleeb.Api.Features.PushOutboxWorker>();
        return builder;
    }
}
