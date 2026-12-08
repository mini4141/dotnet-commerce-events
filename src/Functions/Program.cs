using CommerceEvents.Adapters;
using CommerceEvents.Data;
using Microsoft.Azure.Functions.Worker;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;

// Telemetry: the Functions host sends traces and requests to Application Insights (APPLICATIONINSIGHTS_CONNECTION_STRING)
// and forwards the worker's ILogger output, so the worker needs no Application Insights SDK of its own.
var host = new HostBuilder()
    .ConfigureFunctionsWorkerDefaults()
    .ConfigureServices((ctx, services) =>
    {
        var cfg = ctx.Configuration;
        services.AddDbContext<CommerceDb>(o => o.UseSqlServer(cfg["SQL_CONNECTION"]));
        services.AddStorefrontAdapters(cfg["STOREFRONT_BASE_URL"] ?? "http://storefront-stub:8080");
    })
    .Build();

host.Run();
