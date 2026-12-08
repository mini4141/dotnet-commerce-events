IF NOT EXISTS (SELECT 1 FROM dbo.events)
INSERT INTO dbo.events (name, starts_at, capacity) VALUES
  (N'Harbour Lights Festival', '2027-03-12T19:00:00', 5000),
  (N'Night Market Live', '2027-04-02T18:00:00', 1200),
  (N'Indie Film Weekend', '2027-05-21T10:00:00', 400);
