namespace CommerceEvents.Api;

public interface ICorrelation { string Id { get; } }

public class Correlation : ICorrelation
{
    public string Id { get; set; } = Guid.NewGuid().ToString("N");
}

/// <summary>Reads or creates X-Correlation-Id, echoes it and puts it in every log line of the request.</summary>
public class CorrelationMiddleware(RequestDelegate next, ILogger<CorrelationMiddleware> logger)
{
    public const string Header = "X-Correlation-Id";

    public async Task Invoke(HttpContext ctx, Correlation correlation)
    {
        var id = ctx.Request.Headers[Header].FirstOrDefault();
        if (!string.IsNullOrWhiteSpace(id)) correlation.Id = id;
        ctx.Response.Headers[Header] = correlation.Id;
        using (logger.BeginScope(new Dictionary<string, object> { ["CorrelationId"] = correlation.Id }))
        {
            await next(ctx);
        }
    }
}
