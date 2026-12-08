using System.Collections.Concurrent;

var builder = WebApplication.CreateBuilder(args);
builder.Logging.ClearProviders().AddJsonConsole(o => o.TimestampFormat = "HH:mm:ss.fff ");
var app = builder.Build();

var calls = new ConcurrentQueue<StubCall>();
var counter = 1000;

IResult Record(string adapter, HttpContext ctx, System.Text.Json.JsonElement body)
{
    var id = Interlocked.Increment(ref counter);
    var correlation = ctx.Request.Headers["X-Correlation-Id"].ToString();
    calls.Enqueue(new StubCall(adapter, id, correlation, DateTime.UtcNow, body));
    app.Logger.LogInformation("stub {Adapter} received order {ExternalId} correlation {CorrelationId}", adapter, id, correlation);
    return Results.Json(new { id }, statusCode: 201);
}

app.MapGet("/healthz", () => Results.Ok(new { status = "ok" }));
app.MapPost("/shopify/admin/api/2024-01/orders.json", (HttpContext c, System.Text.Json.JsonElement b) => Record("shopify", c, b));
app.MapPost("/bigcommerce/stores/{hash}/v2/orders", (string hash, HttpContext c, System.Text.Json.JsonElement b) => Record("bigcommerce", c, b));
app.MapGet("/calls", () => calls.Reverse().ToArray());

app.Run();

record StubCall(string Adapter, int ExternalId, string CorrelationId, DateTime ReceivedAt, System.Text.Json.JsonElement Body);
