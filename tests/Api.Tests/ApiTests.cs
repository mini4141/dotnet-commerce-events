using System.Net;
using System.Net.Http.Json;
using CommerceEvents.Api.Messaging;
using CommerceEvents.Data;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;

namespace CommerceEvents.Api.Tests;

public class ApiFactory : WebApplicationFactory<Program>
{
    public FakePublisher Publisher { get; } = new();

    public ApiFactory() => Environment.SetEnvironmentVariable("DB_INIT", "false");

    protected override void ConfigureWebHost(IWebHostBuilder builder) =>
        builder.ConfigureServices(services =>
        {
            foreach (var d in services.Where(d => d.ServiceType == typeof(CommerceDb) || d.ServiceType == typeof(DbContextOptions<CommerceDb>) || d.ServiceType == typeof(DbContextOptions)).ToList())
                services.Remove(d);
            var dbName = Guid.NewGuid().ToString();
            services.AddDbContext<CommerceDb>(o => o.UseInMemoryDatabase(dbName));
            services.AddSingleton<IEventPublisher>(Publisher);
        });
}

public class ApiTests(ApiFactory factory) : IClassFixture<ApiFactory>
{
    [Fact]
    public async Task Post_order_returns_201_with_correlation_header_and_get_lists_it()
    {
        var client = factory.CreateClient();
        client.DefaultRequestHeaders.Add("X-Correlation-Id", "api-test-1");

        var post = await client.PostAsJsonAsync("/orders", new { eventId = 1, channel = "bigcommerce", items = new[] { new { sku = "TICKET-VIP", qty = 1 } } });

        Assert.Equal(HttpStatusCode.Created, post.StatusCode);
        Assert.Equal("api-test-1", post.Headers.GetValues("X-Correlation-Id").Single());
        var list = await client.GetFromJsonAsync<List<System.Text.Json.JsonElement>>("/orders");
        Assert.Contains(list!, o => o.GetProperty("correlationId").GetString() == "api-test-1");
        Assert.Single(factory.Publisher.Published, m => m.CorrelationId == "api-test-1");
    }

    [Fact]
    public async Task Healthz_is_ok()
    {
        var res = await factory.CreateClient().GetAsync("/healthz");
        Assert.Equal(HttpStatusCode.OK, res.StatusCode);
    }
}
