using CommerceEvents.Data;
using MediatR;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;

namespace CommerceEvents.Api.Queries;

public record OrderDto(Guid Id, int EventId, decimal Total, string Status, string Channel, string CorrelationId, DateTime CreatedAt, string[] Items);

public record ListOrdersQuery(int Take = 50) : IRequest<List<OrderDto>>;

public class ListOrdersHandler(CommerceDb db) : IRequestHandler<ListOrdersQuery, List<OrderDto>>
{
    public async Task<List<OrderDto>> Handle(ListOrdersQuery q, CancellationToken ct)
    {
        var rows = await db.Orders.AsNoTracking().Include(o => o.Items)
            .OrderByDescending(o => o.CreatedAt).Take(q.Take).ToListAsync(ct);
        return rows.Select(o => new OrderDto(o.Id, o.EventId, o.Total, o.Status, o.Channel, o.CorrelationId, o.CreatedAt,
            o.Items.Select(i => $"{i.Qty} x {i.Sku}").ToArray())).ToList();
    }
}

public record ListEventsQuery : IRequest<List<Event>>;

public class ListEventsHandler(CommerceDb db) : IRequestHandler<ListEventsQuery, List<Event>>
{
    public Task<List<Event>> Handle(ListEventsQuery q, CancellationToken ct) => db.Events.AsNoTracking().OrderBy(e => e.Id).ToListAsync(ct);
}

/// <summary>Sales per event through the stored procedure dbo.usp_event_sales (null = all events).</summary>
public record GetEventSalesQuery(int? EventId) : IRequest<List<EventSalesRow>>;

public class GetEventSalesHandler(CommerceDb db) : IRequestHandler<GetEventSalesQuery, List<EventSalesRow>>
{
    public Task<List<EventSalesRow>> Handle(GetEventSalesQuery q, CancellationToken ct) =>
        db.Database.SqlQueryRaw<EventSalesRow>("EXEC dbo.usp_event_sales @event_id",
            new SqlParameter("@event_id", (object?)q.EventId ?? DBNull.Value)).ToListAsync(ct);
}
