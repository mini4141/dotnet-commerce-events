using CommerceEvents.Adapters;
using CommerceEvents.Data;
using Microsoft.Azure.Functions.Worker;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;

var host = new HostBuilder()
    .ConfigureFunctionsWorkerDefaults()
    .ConfigureServices((ctx, services) =>
    {
        var cfg = ctx.Configuration;
        services.AddDbContext<CommerceDb>(o => o.UseSqlServer(cfg["SQL_CONNECTION"]));
        services.AddStorefrontAdapters(cfg["STOREFRONT_BASE_URL"] ?? "http://storefront-stub:8080");
        if (!string.IsNullOrEmpty(cfg["APPLICATIONINSIGHTS_CONNECTION_STRING"]))
        {
            services.AddApplicationInsightsTelemetryWorkerService();
            services.ConfigureFunctionsApplicationInsights();
        }
    })
    .Build();

host.Run();
