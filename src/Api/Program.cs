using Azure.Monitor.OpenTelemetry.AspNetCore;
using Azure.Messaging.ServiceBus;
using CommerceEvents.Api;
using CommerceEvents.Api.Commands;
using CommerceEvents.Api.Messaging;
using CommerceEvents.Api.Queries;
using CommerceEvents.Data;
using FluentValidation;
using MediatR;
using Microsoft.EntityFrameworkCore;

var builder = WebApplication.CreateBuilder(args);
builder.Logging.ClearProviders().AddJsonConsole(o => { o.IncludeScopes = true; o.TimestampFormat = "HH:mm:ss.fff "; });

var sqlConnection = builder.Configuration["SQL_CONNECTION"] ?? "";
builder.Services.AddDbContext<CommerceDb>(o => o.UseSqlServer(sqlConnection));
builder.Services.AddScoped<Correlation>();
builder.Services.AddScoped<ICorrelation>(sp => sp.GetRequiredService<Correlation>());
builder.Services.AddMediatR(c => c.RegisterServicesFromAssemblyContaining<Program>());
builder.Services.AddValidatorsFromAssemblyContaining<Program>();
var sbConnection = builder.Configuration["SERVICEBUS_CONNECTION"];
if (!string.IsNullOrEmpty(sbConnection))
{
    builder.Services.AddSingleton(new ServiceBusClient(sbConnection));
    builder.Services.AddSingleton<IEventPublisher, ServiceBusPublisher>();
}
if (!string.IsNullOrEmpty(builder.Configuration["APPLICATIONINSIGHTS_CONNECTION_STRING"]))
    builder.Services.AddOpenTelemetry().UseAzureMonitor();

var app = builder.Build();

if (builder.Configuration.GetValue("DB_INIT", true))
{
    var sqlDir = builder.Configuration["SQL_DIR"] ?? Path.Combine(AppContext.BaseDirectory, "sql");
    await SchemaInitializer.RunAsync(sqlConnection, sqlDir, app.Logger, builder.Configuration.GetValue("DB_CREATE", false));
}

app.UseMiddleware<CorrelationMiddleware>();
app.Use(async (ctx, next) =>
{
    try { await next(); }
    catch (ValidationException ex)
    {
        ctx.Response.StatusCode = 400;
        await ctx.Response.WriteAsJsonAsync(new { errors = ex.Errors.Select(e => e.ErrorMessage) });
    }
});

app.MapGet("/healthz", () => Results.Ok(new { status = "ok" }));
app.MapPost("/orders", async (CreateOrderCommand cmd, IMediator m, CancellationToken ct) =>
{
    var result = await m.Send(cmd, ct);
    return Results.Created($"/orders/{result.Id}", result);
});
app.MapGet("/orders", (IMediator m, CancellationToken ct) => m.Send(new ListOrdersQuery(), ct));
app.MapGet("/events", (IMediator m, CancellationToken ct) => m.Send(new ListEventsQuery(), ct));
app.MapGet("/events/sales", (IMediator m, CancellationToken ct) => m.Send(new GetEventSalesQuery(null), ct));
app.MapGet("/events/{id:int}/sales", async (int id, IMediator m, CancellationToken ct) =>
    (await m.Send(new GetEventSalesQuery(id), ct)).FirstOrDefault() is { } row ? Results.Ok(row) : Results.NotFound());

app.Run();

public partial class Program;
