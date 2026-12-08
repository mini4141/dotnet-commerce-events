using CommerceEvents.Api.Commands;
using CommerceEvents.Api.Queries;
using CommerceEvents.Data;
using Microsoft.Extensions.Logging.Abstractions;

namespace CommerceEvents.Api.Tests;

public class HandlerTests
{
    [Fact]
    public async Task CreateOrder_stores_order_and_publishes_event_with_correlation_id()
    {
        using var db = TestDb.Create();
        var publisher = new FakePublisher();
        var handler = new CreateOrderHandler(db, publisher, new FixedCorrelation("corr-1"), new CreateOrderValidator(), NullLogger<CreateOrderHandler>.Instance);

        var result = await handler.Handle(new CreateOrderCommand(1, "shopify", [new OrderLine("TICKET-GA", 2), new OrderLine("MUG", 1)]), default);

        Assert.Equal(OrderStatus.New, result.Status);
        Assert.Equal(102m, result.Total);
        Assert.Single(db.Orders);
        var evt = Assert.Single(publisher.Published);
        Assert.Equal("corr-1", evt.CorrelationId);
        Assert.Equal(result.Id, evt.OrderId);
    }

    [Fact]
    public async Task ListOrders_returns_newest_first_with_items()
    {
        using var db = TestDb.Create();
        db.Orders.Add(new Order { Id = Guid.NewGuid(), EventId = 1, Total = 10, CorrelationId = "a", CreatedAt = DateTime.UtcNow.AddMinutes(-5), Items = [new OrderItem { Sku = "MUG", Qty = 1 }] });
        db.Orders.Add(new Order { Id = Guid.NewGuid(), EventId = 1, Total = 45, CorrelationId = "b", CreatedAt = DateTime.UtcNow, Items = [new OrderItem { Sku = "TICKET-GA", Qty = 1 }] });
        await db.SaveChangesAsync();

        var orders = await new ListOrdersHandler(db).Handle(new ListOrdersQuery(), default);

        Assert.Equal(["b", "a"], orders.Select(o => o.CorrelationId));
        Assert.Equal("1 x TICKET-GA", orders[0].Items[0]);
    }
}
