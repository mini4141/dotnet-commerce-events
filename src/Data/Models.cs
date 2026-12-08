namespace CommerceEvents.Data;

public class Event
{
    public int Id { get; set; }
    public string Name { get; set; } = "";
    public DateTime StartsAt { get; set; }
    public int Capacity { get; set; }
}

public class Order
{
    public Guid Id { get; set; }
    public int EventId { get; set; }
    public decimal Total { get; set; }
    public string Status { get; set; } = OrderStatus.New;
    public string Channel { get; set; } = "shopify";
    public string CorrelationId { get; set; } = "";
    public DateTime CreatedAt { get; set; }
    public List<OrderItem> Items { get; set; } = new();
}

public class OrderItem
{
    public int Id { get; set; }
    public Guid OrderId { get; set; }
    public string Sku { get; set; } = "";
    public int Qty { get; set; }
}

public static class OrderStatus
{
    public const string New = "New";
    public const string Synced = "Synced";
}

public static class Channels
{
    public const string Shopify = "shopify";
    public const string BigCommerce = "bigcommerce";
}

/// <summary>Row returned by dbo.usp_event_sales.</summary>
public class EventSalesRow
{
    public int EventId { get; set; }
    public string EventName { get; set; } = "";
    public int Capacity { get; set; }
    public int Orders { get; set; }
    public int SyncedOrders { get; set; }
    public int TicketsSold { get; set; }
    public decimal Revenue { get; set; }
}

/// <summary>Message published to the Service Bus topic "orders".</summary>
public record OrderCreated(Guid OrderId, int EventId, string Channel, decimal Total, string CorrelationId);
