import { useCallback, useEffect, useState } from "react";
import { createOrder, getEvents, getOrders, getSales, type EventRow, type Order, type Sales } from "./api";

const SKUS = ["TICKET-GA", "TICKET-VIP", "SHIRT-M", "MUG"];

export function App() {
  const [events, setEvents] = useState<EventRow[]>([]);
  const [sales, setSales] = useState<Sales[]>([]);
  const [orders, setOrders] = useState<Order[]>([]);
  const [eventId, setEventId] = useState(1);
  const [channel, setChannel] = useState("shopify");
  const [sku, setSku] = useState("TICKET-GA");
  const [qty, setQty] = useState(2);
  const [message, setMessage] = useState("");

  const refresh = useCallback(async () => {
    try {
      const [s, o] = await Promise.all([getSales(), getOrders()]);
      setSales(s);
      setOrders(o);
    } catch (e) {
      setMessage(String(e));
    }
  }, []);

  useEffect(() => {
    getEvents().then(setEvents).catch((e) => setMessage(String(e)));
    refresh();
    const t = setInterval(refresh, 2000);
    return () => clearInterval(t);
  }, [refresh]);

  async function submit(e: React.FormEvent) {
    e.preventDefault();
    try {
      const r = await createOrder(eventId, channel, sku, qty);
      setMessage(`Order ${r.id.slice(0, 8)} created, correlation ${r.correlationId}`);
      refresh();
    } catch (err) {
      setMessage(String(err));
    }
  }

  return (
    <main>
      <h1>Commerce Events Admin</h1>

      <section>
        <h2>Event sales</h2>
        <table data-testid="sales">
          <thead><tr><th>Event</th><th>Orders</th><th>Synced</th><th>Tickets sold</th><th>Capacity</th><th>Revenue</th></tr></thead>
          <tbody>
            {sales.map((s) => (
              <tr key={s.eventId}><td>{s.eventName}</td><td>{s.orders}</td><td>{s.syncedOrders}</td><td>{s.ticketsSold}</td><td>{s.capacity}</td><td>{s.revenue.toFixed(2)}</td></tr>
            ))}
          </tbody>
        </table>
      </section>

      <section>
        <h2>Create order</h2>
        <form onSubmit={submit}>
          <label>Event
            <select value={eventId} onChange={(e) => setEventId(Number(e.target.value))} aria-label="Event">
              {events.map((ev) => <option key={ev.id} value={ev.id}>{ev.name}</option>)}
            </select>
          </label>
          <label>Channel
            <select value={channel} onChange={(e) => setChannel(e.target.value)} aria-label="Channel">
              <option value="shopify">Shopify</option>
              <option value="bigcommerce">BigCommerce</option>
            </select>
          </label>
          <label>Item
            <select value={sku} onChange={(e) => setSku(e.target.value)} aria-label="Item">
              {SKUS.map((s) => <option key={s}>{s}</option>)}
            </select>
          </label>
          <label>Qty
            <input type="number" min={1} max={20} value={qty} onChange={(e) => setQty(Number(e.target.value))} aria-label="Qty" />
          </label>
          <button type="submit">Create order</button>
        </form>
        <p className="message" data-testid="message">{message}</p>
      </section>

      <section>
        <h2>Orders</h2>
        <table data-testid="orders">
          <thead><tr><th>Order</th><th>Event</th><th>Channel</th><th>Items</th><th>Total</th><th>Status</th><th>Correlation id</th></tr></thead>
          <tbody>
            {orders.map((o) => (
              <tr key={o.id}>
                <td>{o.id.slice(0, 8)}</td><td>{o.eventId}</td><td>{o.channel}</td><td>{o.items.join(", ")}</td><td>{o.total.toFixed(2)}</td>
                <td><span className={`badge ${o.status}`}>{o.status}</span></td><td className="mono">{o.correlationId}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </section>
    </main>
  );
}
