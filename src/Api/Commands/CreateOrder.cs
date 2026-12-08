using CommerceEvents.Api.Messaging;
using CommerceEvents.Data;
using FluentValidation;
using MediatR;

namespace CommerceEvents.Api.Commands;

public record OrderLine(string Sku, int Qty);

public record CreateOrderCommand(int EventId, string Channel, List<OrderLine> Items) : IRequest<CreateOrderResult>;

public record CreateOrderResult(Guid Id, string Status, string CorrelationId, decimal Total);

public class CreateOrderValidator : AbstractValidator<CreateOrderCommand>
{
    public CreateOrderValidator()
    {
        RuleFor(x => x.Channel).Must(c => c is Channels.Shopify or Channels.BigCommerce).WithMessage("channel must be shopify or bigcommerce");
        RuleFor(x => x.Items).NotEmpty();
        RuleForEach(x => x.Items).ChildRules(i => i.RuleFor(l => l.Qty).InclusiveBetween(1, 20));
    }
}

public class CreateOrderHandler(CommerceDb db, IEventPublisher publisher, ICorrelation correlation, IValidator<CreateOrderCommand> validator, ILogger<CreateOrderHandler> logger)
    : IRequestHandler<CreateOrderCommand, CreateOrderResult>
{
    private static readonly Dictionary<string, decimal> Prices = new()
    {
        ["TICKET-GA"] = 45m, ["TICKET-VIP"] = 120m, ["SHIRT-M"] = 25m, ["MUG"] = 12m
    };

    public async Task<CreateOrderResult> Handle(CreateOrderCommand cmd, CancellationToken ct)
    {
        await validator.ValidateAndThrowAsync(cmd, ct);
        var order = new Order
        {
            Id = Guid.NewGuid(),
            EventId = cmd.EventId,
            Channel = cmd.Channel,
            Status = OrderStatus.New,
            CorrelationId = correlation.Id,
            CreatedAt = DateTime.UtcNow,
            Items = cmd.Items.Select(i => new OrderItem { Sku = i.Sku, Qty = i.Qty }).ToList()
        };
        order.Total = order.Items.Sum(i => Prices.GetValueOrDefault(i.Sku, 10m) * i.Qty);
        db.Orders.Add(order);
        await db.SaveChangesAsync(ct);
        logger.LogInformation("Command CreateOrder stored order {OrderId} total {Total} correlation {CorrelationId}", order.Id, order.Total, correlation.Id);
        await publisher.PublishOrderCreatedAsync(new OrderCreated(order.Id, order.EventId, order.Channel, order.Total, order.CorrelationId), ct);
        return new CreateOrderResult(order.Id, order.Status, order.CorrelationId, order.Total);
    }
}
