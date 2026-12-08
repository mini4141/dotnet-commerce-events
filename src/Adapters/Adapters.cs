using System.Net.Http.Json;
using CommerceEvents.Data;
using Microsoft.Extensions.DependencyInjection;

namespace CommerceEvents.Adapters;

internal static class Http
{
    public const string CorrelationHeader = "X-Correlation-Id";

    public static async Task<(int Status, string Id)> PostAsync(HttpClient http, string path, object body, string correlationId, string idProperty, CancellationToken ct)
    {
        using var req = new HttpRequestMessage(HttpMethod.Post, path) { Content = JsonContent.Create(body) };
        req.Headers.Add(CorrelationHeader, correlationId);
        using var res = await http.SendAsync(req, ct);
        res.EnsureSuccessStatusCode();
        var json = await res.Content.ReadFromJsonAsync<System.Text.Json.JsonElement>(ct);
        return ((int)res.StatusCode, json.GetProperty(idProperty).ToString());
    }
}

/// <summary>Shopify-like Admin API: POST /admin/api/2024-01/orders.json</summary>
public class ShopifyAdapter(HttpClient http) : IStorefrontAdapter
{
    public string Channel => Channels.Shopify;

    public async Task<AdapterResult> PushOrderAsync(Order order, string correlationId, CancellationToken ct = default)
    {
        var body = new
        {
            order = new
            {
                name = $"#{order.Id.ToString()[..8]}",
                total_price = order.Total.ToString("0.00", System.Globalization.CultureInfo.InvariantCulture),
                line_items = order.Items.Select(i => new { sku = i.Sku, quantity = i.Qty }),
                note_attributes = new[] { new { name = "correlation_id", value = correlationId } }
            }
        };
        var (status, id) = await Http.PostAsync(http, "shopify/admin/api/2024-01/orders.json", body, correlationId, "id", ct);
        return new AdapterResult("shopify", id, status);
    }
}

/// <summary>BigCommerce-like V2 API: POST /stores/{hash}/v2/orders</summary>
public class BigCommerceAdapter(HttpClient http) : IStorefrontAdapter
{
    public string Channel => Channels.BigCommerce;

    public async Task<AdapterResult> PushOrderAsync(Order order, string correlationId, CancellationToken ct = default)
    {
        var body = new
        {
            status_id = 11,
            total_inc_tax = order.Total.ToString("0.00", System.Globalization.CultureInfo.InvariantCulture),
            staff_notes = $"correlation_id={correlationId}",
            products = order.Items.Select(i => new { sku = i.Sku, quantity = i.Qty })
        };
        var (status, id) = await Http.PostAsync(http, "bigcommerce/stores/demo/v2/orders", body, correlationId, "id", ct);
        return new AdapterResult("bigcommerce", id, status);
    }
}

public static class AdapterRegistration
{
    public static IServiceCollection AddStorefrontAdapters(this IServiceCollection services, string baseUrl)
    {
        var uri = new Uri(baseUrl.TrimEnd('/') + "/");
        services.AddHttpClient<ShopifyAdapter>(c => c.BaseAddress = uri);
        services.AddHttpClient<BigCommerceAdapter>(c => c.BaseAddress = uri);
        services.AddTransient<IStorefrontAdapter>(sp => sp.GetRequiredService<ShopifyAdapter>());
        services.AddTransient<IStorefrontAdapter>(sp => sp.GetRequiredService<BigCommerceAdapter>());
        return services;
    }
}
