using System.Text.Json;
using Azure.Messaging.ServiceBus;
using CommerceEvents.Adapters;
using CommerceEvents.Data;
using Microsoft.Azure.Functions.Worker;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;

namespace CommerceEvents.Functions;

public class SyncOrder(CommerceDb db, IEnumerable<IStorefrontAdapter> adapters, ILogger<SyncOrder> logger)
{
    /// <summary>Topic orders / subscription sync: push the order to the storefront adapter, mark it Synced, report on the queue sync-results.</summary>
    [Function("SyncOrder")]
    [ServiceBusOutput("sync-results", Connection = "ServiceBus")]
    public async Task<string> Run(
        [ServiceBusTrigger("orders", "sync", Connection = "ServiceBus")] ServiceBusReceivedMessage message,
        CancellationToken ct)
    {
        var evt = JsonSerializer.Deserialize<OrderCreated>(message.Body.ToString(), new JsonSerializerOptions(JsonSerializerDefaults.Web))!;
        var correlationId = message.CorrelationId ?? evt.CorrelationId;
        using var scope = logger.BeginScope(new Dictionary<string, object> { ["CorrelationId"] = correlationId });

        logger.LogInformation("Function SyncOrder received OrderCreated {OrderId} correlation {CorrelationId}", evt.OrderId, correlationId);
        var order = await db.Orders.Include(o => o.Items).FirstAsync(o => o.Id == evt.OrderId, ct);
        var adapter = adapters.First(a => a.Channel == order.Channel);
        var result = await adapter.PushOrderAsync(order, correlationId, ct);
        order.Status = OrderStatus.Synced;
        await db.SaveChangesAsync(ct);
        logger.LogInformation("Function SyncOrder pushed {OrderId} to {Adapter} external id {ExternalId}, status Synced, correlation {CorrelationId}",
            order.Id, result.Adapter, result.ExternalId, correlationId);
        return JsonSerializer.Serialize(new { order.Id, result.Adapter, result.ExternalId, Status = order.Status, CorrelationId = correlationId });
    }
}
