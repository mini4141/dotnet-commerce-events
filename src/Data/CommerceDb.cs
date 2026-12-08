using Microsoft.EntityFrameworkCore;

namespace CommerceEvents.Data;

public class CommerceDb(DbContextOptions<CommerceDb> options) : DbContext(options)
{
    public DbSet<Event> Events => Set<Event>();
    public DbSet<Order> Orders => Set<Order>();
    public DbSet<OrderItem> OrderItems => Set<OrderItem>();

    protected override void OnModelCreating(ModelBuilder b)
    {
        b.Entity<Event>(e =>
        {
            e.ToTable("events");
            e.Property(x => x.Id).HasColumnName("id");
            e.Property(x => x.Name).HasColumnName("name");
            e.Property(x => x.StartsAt).HasColumnName("starts_at");
            e.Property(x => x.Capacity).HasColumnName("capacity");
        });
        b.Entity<Order>(e =>
        {
            e.ToTable("orders");
            e.Property(x => x.Id).HasColumnName("id").ValueGeneratedNever();
            e.Property(x => x.EventId).HasColumnName("event_id");
            e.Property(x => x.Total).HasColumnName("total").HasPrecision(10, 2);
            e.Property(x => x.Status).HasColumnName("status");
            e.Property(x => x.Channel).HasColumnName("channel");
            e.Property(x => x.CorrelationId).HasColumnName("correlation_id");
            e.Property(x => x.CreatedAt).HasColumnName("created_at");
            e.HasMany(x => x.Items).WithOne().HasForeignKey(x => x.OrderId);
        });
        b.Entity<OrderItem>(e =>
        {
            e.ToTable("order_items");
            e.Property(x => x.Id).HasColumnName("id");
            e.Property(x => x.OrderId).HasColumnName("order_id");
            e.Property(x => x.Sku).HasColumnName("sku");
            e.Property(x => x.Qty).HasColumnName("qty");
        });
        b.Entity<EventSalesRow>().HasNoKey().ToView(null);
    }
}
