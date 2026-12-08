using CommerceEvents.Data;

namespace CommerceEvents.Adapters;

public record AdapterResult(string Adapter, string ExternalId, int StatusCode);

/// <summary>One storefront integration. Implementations call a Shopify-like or BigCommerce-like API.</summary>
public interface IStorefrontAdapter
{
    string Channel { get; }
    Task<AdapterResult> PushOrderAsync(Order order, string correlationId, CancellationToken ct = default);
}
