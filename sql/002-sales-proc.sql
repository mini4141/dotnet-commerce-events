-- Sales per event. NULL returns every event.
CREATE OR ALTER PROCEDURE dbo.usp_event_sales @event_id INT = NULL
AS
BEGIN
  SET NOCOUNT ON;
  SELECT e.id AS EventId,
         e.name AS EventName,
         e.capacity AS Capacity,
         (SELECT COUNT(*) FROM dbo.orders o WHERE o.event_id = e.id) AS Orders,
         (SELECT COUNT(*) FROM dbo.orders o WHERE o.event_id = e.id AND o.status = 'Synced') AS SyncedOrders,
         (SELECT CAST(ISNULL(SUM(i.qty), 0) AS INT) FROM dbo.order_items i
            JOIN dbo.orders o ON o.id = i.order_id
            WHERE o.event_id = e.id AND i.sku LIKE 'TICKET-%') AS TicketsSold,
         (SELECT CAST(ISNULL(SUM(o.total), 0) AS DECIMAL(10,2)) FROM dbo.orders o WHERE o.event_id = e.id) AS Revenue
  FROM dbo.events e
  WHERE @event_id IS NULL OR e.id = @event_id
  ORDER BY e.id;
END
