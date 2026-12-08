using System.Text.Json;
using Azure.Messaging.ServiceBus;
using CommerceEvents.Data;

namespace CommerceEvents.Api.Messaging;

public interface IEventPublisher
{
    Task PublishOrderCreatedAsync(OrderCreated message, CancellationToken ct);
}

/// <summary>Publishes OrderCreated to the Service Bus topic "orders".</summary>
public sealed class ServiceBusPublisher(ServiceBusClient client, ILogger<ServiceBusPublisher> logger) : IEventPublisher, IAsyncDisposable
{
    private readonly ServiceBusSender _sender = client.CreateSender("orders");

    public async Task PublishOrderCreatedAsync(OrderCreated message, CancellationToken ct)
    {
        var sb = new ServiceBusMessage(JsonSerializer.Serialize(message))
        {
            MessageId = message.OrderId.ToString(),
            CorrelationId = message.CorrelationId,
            Subject = "OrderCreated",
            ContentType = "application/json"
        };
        await _sender.SendMessageAsync(sb, ct);
        logger.LogInformation("Published OrderCreated {OrderId} to topic orders correlation {CorrelationId}", message.OrderId, message.CorrelationId);
    }

    public ValueTask DisposeAsync() => _sender.DisposeAsync();
}
