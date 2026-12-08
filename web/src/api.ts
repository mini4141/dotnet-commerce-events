export type EventRow = { id: number; name: string; startsAt: string; capacity: number };
export type Sales = { eventId: number; eventName: string; capacity: number; orders: number; syncedOrders: number; ticketsSold: number; revenue: number };
export type Order = { id: string; eventId: number; total: number; status: string; channel: string; correlationId: string; createdAt: string; items: string[] };

async function get<T>(path: string): Promise<T> {
  const r = await fetch(`/api${path}`);
  if (!r.ok) throw new Error(`${path} ${r.status}`);
  return r.json();
}

export const getEvents = () => get<EventRow[]>("/events");
export const getSales = () => get<Sales[]>("/events/sales");
export const getOrders = () => get<Order[]>("/orders");

export async function createOrder(eventId: number, channel: string, sku: string, qty: number): Promise<{ id: string; correlationId: string }> {
  const r = await fetch("/api/orders", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ eventId, channel, items: [{ sku, qty }] }),
  });
  if (!r.ok) throw new Error(`create order ${r.status}`);
  return r.json();
}
