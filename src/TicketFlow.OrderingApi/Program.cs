using System.Collections.Concurrent;
using System.Net.Http.Json;
using System.Text.Json;
using Microsoft.AspNetCore.Diagnostics.HealthChecks;
using Microsoft.Extensions.Diagnostics.HealthChecks;

var builder = WebApplication.CreateBuilder(args);

var catalogBaseUrl = Environment.GetEnvironmentVariable("CATALOG_API_URL") ?? "http://catalog-api:8080";

builder.Services.AddHttpClient("catalog", client =>
{
    client.BaseAddress = new Uri(catalogBaseUrl);
    client.Timeout = TimeSpan.FromSeconds(3);
});

builder.Services.AddSingleton<OrderStore>();
builder.Services.AddHealthChecks()
    .AddCheck("live", () => HealthCheckResult.Healthy("OrderingApi process is alive"), tags: ["live"])
    .AddAsyncCheck("catalog-dependency", async ct =>
    {
        try
        {
            using var http = new HttpClient { BaseAddress = new Uri(catalogBaseUrl), Timeout = TimeSpan.FromSeconds(2) };
            var resp = await http.GetAsync("/health/ready", ct);
            return resp.IsSuccessStatusCode
                ? HealthCheckResult.Healthy("CatalogApi dependency is ready")
                : HealthCheckResult.Unhealthy($"CatalogApi returned {(int)resp.StatusCode}");
        }
        catch (Exception ex)
        {
            return HealthCheckResult.Unhealthy($"CatalogApi unreachable: {ex.Message}");
        }
    }, tags: ["ready"]);

var app = builder.Build();

static Task WriteHealthJson(HttpContext ctx, HealthReport report)
{
    ctx.Response.ContentType = "application/json";
    var payload = new
    {
        service = "TicketFlow.OrderingApi",
        status = report.Status.ToString(),
        checkedAtUtc = DateTimeOffset.UtcNow,
        checks = report.Entries.ToDictionary(
            e => e.Key,
            e => new { status = e.Value.Status.ToString(), description = e.Value.Description })
    };
    return ctx.Response.WriteAsync(JsonSerializer.Serialize(payload));
}

app.MapHealthChecks("/health/live", new HealthCheckOptions
{
    Predicate = check => check.Tags.Contains("live"),
    ResponseWriter = WriteHealthJson
});

app.MapHealthChecks("/health/ready", new HealthCheckOptions
{
    Predicate = check => check.Tags.Contains("ready"),
    ResponseWriter = WriteHealthJson
});

app.MapGet("/api/version", () => Results.Ok(new
{
    service = "TicketFlow.OrderingApi",
    version = Environment.GetEnvironmentVariable("RELEASE_TAG") ?? "local-dev",
    gitSha = Environment.GetEnvironmentVariable("GIT_SHA") ?? "local",
    environment = Environment.GetEnvironmentVariable("ENVIRONMENT_NAME") ?? "LOCAL",
    catalogApiUrl = catalogBaseUrl,
    hostname = Environment.MachineName
}));

app.MapGet("/api/orders", (OrderStore store) => Results.Ok(store.GetAll()));

app.MapPost("/api/orders", async (CreateOrderRequest req, IHttpClientFactory httpFactory, OrderStore store, CancellationToken ct) =>
{
    if (req.Quantity <= 0)
        return Results.BadRequest(new { error = "Quantity must be greater than zero." });

    var client = httpFactory.CreateClient("catalog");
    using var resp = await client.GetAsync($"/api/events/{req.EventId}", ct);
    if (!resp.IsSuccessStatusCode)
        return Results.BadRequest(new { error = $"Event {req.EventId} not found in CatalogApi." });

    var ev = await resp.Content.ReadFromJsonAsync<CatalogEventDto>(cancellationToken: ct);
    if (ev is null)
        return Results.Problem("Failed to deserialize event from CatalogApi.");

    var order = store.Add(ev.Id, ev.Title, req.CustomerName, req.Quantity, ev.Price * req.Quantity);
    return Results.Created($"/api/orders/{order.Id}", order);
});

app.Run();

public sealed record CreateOrderRequest(int EventId, string CustomerName, int Quantity);
public sealed record CatalogEventDto(int Id, string Title, decimal Price);
public sealed record OrderItem(Guid Id, int EventId, string EventTitle, string CustomerName, int Quantity, decimal TotalAmount, DateTimeOffset CreatedAtUtc);

public sealed class OrderStore
{
    private readonly ConcurrentBag<OrderItem> _orders = [];

    public IReadOnlyCollection<OrderItem> GetAll() => _orders.OrderByDescending(o => o.CreatedAtUtc).ToArray();

    public OrderItem Add(int eventId, string eventTitle, string customerName, int quantity, decimal totalAmount)
    {
        var item = new OrderItem(Guid.NewGuid(), eventId, eventTitle, customerName, quantity, totalAmount, DateTimeOffset.UtcNow);
        _orders.Add(item);
        return item;
    }
}

public partial class Program;
