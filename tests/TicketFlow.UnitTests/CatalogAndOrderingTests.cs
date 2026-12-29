using Xunit;

namespace TicketFlow.UnitTests;

public class CatalogAndOrderingTests
{
    [Fact]
    public void CatalogStore_ReturnsSeededEvents()
    {
        var store = new CatalogStore();
        var events = store.GetAll();
        Assert.True(events.Count >= 3);
        Assert.NotNull(store.GetById(1));
    }

    [Fact]
    public void OrderStore_AddsAndReturnsOrder()
    {
        var store = new OrderStore();
        var order = store.Add(1, "DevOps Summit Cairo 2026", "Ahmed", 2, 240.00m);
        Assert.Equal(240.00m, order.TotalAmount);
        Assert.Single(store.GetAll());
    }
}
