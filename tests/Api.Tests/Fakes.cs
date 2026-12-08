using CommerceEvents.Api;
using CommerceEvents.Api.Messaging;
using CommerceEvents.Data;
using Microsoft.EntityFrameworkCore;

namespace CommerceEvents.Api.Tests;

public class FakePublisher : IEventPublisher
{
    public List<OrderCreated> Published { get; } = new();
    public Task PublishOrderCreatedAsync(OrderCreated message, CancellationToken ct) { Published.Add(message); return Task.CompletedTask; }
}

public class FixedCorrelation(string id) : ICorrelation { public string Id { get; } = id; }

public static class TestDb
{
    public static CommerceDb Create()
    {
        var options = new DbContextOptionsBuilder<CommerceDb>().UseInMemoryDatabase(Guid.NewGuid().ToString()).Options;
        return new CommerceDb(options);
    }
}
