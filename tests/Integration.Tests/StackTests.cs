using System.Net.Http.Json;
using System.Text.Json;
using Azure.Messaging.ServiceBus;

namespace CommerceEvents.Integration.Tests;

/// <summary>Runs against the full stack (scripts/dev-up.sh): API, SQL Server, Service Bus emulator, Function, storefront stub.</summary>
public class StackTests
{
    private static readonly string ApiUrl = Environment.GetEnvironmentVariable("API_URL") ?? "http://localhost:8081";
    private static readonly string StubUrl = Environment.GetEnvironmentVariable("STUB_URL") ?? "http://localhost:8082";
    private static readonly string SbConnection = Environment.GetEnvironmentVariable("SERVICEBUS_CONNECTION")
        ?? "Endpoint=sb://localhost;SharedAccessKeyName=RootManageSharedAccessKey;SharedAccessKey=SAS_KEY_VALUE;UseDevelopmentEmulator=true;";

    private static async Task<JsonElement> WaitForOrderAsync(HttpClient http, string correlationId, string status, TimeSpan timeout)
    {
        var deadline = DateTime.UtcNow + timeout;
        while (DateTime.UtcNow < deadline)
        {
            var orders = await http.GetFromJsonAsync<List<JsonElement>>($"{ApiUrl}/orders");
            var hit = orders!.FirstOrDefault(o => o.GetProperty("correlationId").GetString() == correlationId && o.GetProperty("status").GetString() == status);
            if (hit.ValueKind == JsonValueKind.Object) return hit;
            await Task.Delay(1000);
        }
        throw new TimeoutException($"order {correlationId} never reached {status}");
    }

    [Fact]
    public async Task Order_flows_api_to_servicebus_to_function_to_storefront_stub()
    {
        using var http = new HttpClient();
        var correlationId = "it-" + Guid.NewGuid().ToString("N")[..12];

        // The audit-test subscription gets its own copy of every message on the topic.
        await using var sb = new ServiceBusClient(SbConnection);
        await using var receiver = sb.CreateReceiver("orders", "audit-test");

        using var req = new HttpRequestMessage(HttpMethod.Post, $"{ApiUrl}/orders")
        {
            Content = JsonContent.Create(new { eventId = 1, channel = "shopify", items = new[] { new { sku = "TICKET-GA", qty = 2 } } })
        };
        req.Headers.Add("X-Correlation-Id", correlationId);
        var res = await http.SendAsync(req);
        res.EnsureSuccessStatusCode();

        // 1. the event reached Service Bus with the same correlation id
        var found = false;
        for (var i = 0; i < 20 && !found; i++)
        {
            foreach (var m in await receiver.ReceiveMessagesAsync(10, TimeSpan.FromSeconds(2)))
            {
                await receiver.CompleteMessageAsync(m);
                if (m.CorrelationId == correlationId) found = true;
            }
        }
        Assert.True(found, "no OrderCreated message with the correlation id on topic orders");

        // 2. the Function synced it
        await WaitForOrderAsync(http, correlationId, "Synced", TimeSpan.FromSeconds(60));

        // 3. the storefront stub recorded the call with the same correlation id
        var calls = await http.GetFromJsonAsync<List<JsonElement>>($"{StubUrl}/calls");
        Assert.Contains(calls!, c => c.GetProperty("correlationId").GetString() == correlationId && c.GetProperty("adapter").GetString() == "shopify");
    }

    [Fact]
    public async Task Function_reports_the_sync_result_on_the_sync_results_queue()
    {
        using var http = new HttpClient();
        var correlationId = "it-q-" + Guid.NewGuid().ToString("N")[..10];
        await using var sb = new ServiceBusClient(SbConnection);
        await using var receiver = sb.CreateReceiver("sync-results");
        using var req = new HttpRequestMessage(HttpMethod.Post, $"{ApiUrl}/orders")
        {
            Content = JsonContent.Create(new { eventId = 3, channel = "shopify", items = new[] { new { sku = "MUG", qty = 2 } } })
        };
        req.Headers.Add("X-Correlation-Id", correlationId);
        (await http.SendAsync(req)).EnsureSuccessStatusCode();

        string? body = null;
        for (var i = 0; i < 30 && body is null; i++)
        {
            foreach (var m in await receiver.ReceiveMessagesAsync(10, TimeSpan.FromSeconds(2)))
            {
                await receiver.CompleteMessageAsync(m);
                if (m.Body.ToString().Contains(correlationId)) body = m.Body.ToString();
            }
        }
        Assert.NotNull(body);
        Assert.Contains("Synced", body);
        var dir = Environment.GetEnvironmentVariable("PROOF_DIR");
        if (!string.IsNullOrEmpty(dir)) await File.WriteAllTextAsync(Path.Combine(dir, "servicebus-sync-result.json"), body);
    }

    [Fact]
    public async Task Bigcommerce_order_is_recorded_by_the_second_stub()
    {
        using var http = new HttpClient();
        var correlationId = "it-bc-" + Guid.NewGuid().ToString("N")[..10];
        using var req = new HttpRequestMessage(HttpMethod.Post, $"{ApiUrl}/orders")
        {
            Content = JsonContent.Create(new { eventId = 2, channel = "bigcommerce", items = new[] { new { sku = "SHIRT-M", qty = 1 } } })
        };
        req.Headers.Add("X-Correlation-Id", correlationId);
        (await http.SendAsync(req)).EnsureSuccessStatusCode();

        await WaitForOrderAsync(http, correlationId, "Synced", TimeSpan.FromSeconds(60));
        var calls = await http.GetFromJsonAsync<List<JsonElement>>($"{StubUrl}/calls");
        Assert.Contains(calls!, c => c.GetProperty("correlationId").GetString() == correlationId && c.GetProperty("adapter").GetString() == "bigcommerce");
    }

    [Fact]
    public async Task Event_sales_come_from_the_stored_procedure()
    {
        using var http = new HttpClient();
        var sales = await http.GetFromJsonAsync<List<JsonElement>>($"{ApiUrl}/events/sales");
        Assert.NotEmpty(sales!);
        Assert.True(sales!.Sum(s => s.GetProperty("orders").GetInt32()) >= 1);
        var one = await http.GetFromJsonAsync<JsonElement>($"{ApiUrl}/events/1/sales");
        Assert.Equal(1, one.GetProperty("eventId").GetInt32());
    }
}
