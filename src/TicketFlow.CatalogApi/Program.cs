using System.Text.Json;
using Microsoft.AspNetCore.Diagnostics.HealthChecks;
using Microsoft.Extensions.Diagnostics.HealthChecks;

var builder = WebApplication.CreateBuilder(args);

var startupDelaySeconds = int.TryParse(
    Environment.GetEnvironmentVariable("CATALOG_STARTUP_DELAY_SECONDS"), out var delay)
    ? Math.Clamp(delay, 0, 60)
    : 0;

var readyAtUtc = DateTimeOffset.UtcNow.AddSeconds(startupDelaySeconds);

builder.Services.AddSingleton<CatalogStore>();
builder.Services.AddHealthChecks()
    .AddCheck("live", () => HealthCheckResult.Healthy("CatalogApi process is alive"), tags: ["live"])
    .AddCheck("ready", () => DateTimeOffset.UtcNow >= readyAtUtc
        ? HealthCheckResult.Healthy("CatalogApi is ready to serve traffic")
        : HealthCheckResult.Unhealthy($"CatalogApi warming up until {readyAtUtc:O}"), tags: ["ready"]);

var app = builder.Build();

static Task WriteHealthJson(HttpContext ctx, HealthReport report)
{
    ctx.Response.ContentType = "application/json";
    var payload = new
    {
        service = "TicketFlow.CatalogApi",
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
    service = "TicketFlow.CatalogApi",
    version = Environment.GetEnvironmentVariable("RELEASE_TAG") ?? "local-dev",
    gitSha = Environment.GetEnvironmentVariable("GIT_SHA") ?? "local",
    environment = Environment.GetEnvironmentVariable("ENVIRONMENT_NAME") ?? "LOCAL",
    hostname = Environment.MachineName
}));

app.MapGet("/api/events", (CatalogStore store) => Results.Ok(store.GetAll()));

app.MapGet("/api/events/{id:int}", (int id, CatalogStore store) =>
{
    var ev = store.GetById(id);
    return ev is null ? Results.NotFound(new { error = $"Event {id} not found" }) : Results.Ok(ev);
});

app.Run();

public sealed record EventItem(int Id, string Title, string Venue, decimal Price, int AvailableSeats);

public sealed class CatalogStore
{
    private readonly List<EventItem> _events =
    [
        new(1, "DevOps Summit Cairo 2026", "Nile Tech Hall", 120.00m, 150),
        new(2, "Distributed Systems Live", "Alexandria Arena", 95.00m, 80),
        new(3, "Kubernetes & Linux Ops Night", "Smart Village Dome", 60.00m, 200)
    ];

    public IReadOnlyList<EventItem> GetAll() => _events;
    public EventItem? GetById(int id) => _events.FirstOrDefault(e => e.Id == id);
}

public partial class Program;
