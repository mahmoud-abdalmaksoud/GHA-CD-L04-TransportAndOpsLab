# GHA-CD-L04-TransportAndOpsLab

**Lesson 04 — Deployment Transport & Server Ops: Hardened SSH & Symlinks vs. Self-Hosted Runners**

## Domain & Architecture
- **CatalogApi** (`.NET 10 Web API`, port `127.0.0.1:5001`) — Serves event listings + `/health/live` & `/health/ready` (supports `CATALOG_STARTUP_DELAY_SECONDS` for orchestration experiments).
- **OrderingApi** (`.NET 10 Web API`, port `127.0.0.1:5002`) — Depends on `CatalogApi` to validate event IDs before creating orders + `/health/ready` checks `CatalogApi`.
- **TicketFlow Web** (`Angular 19 Standalone SPA`, port `127.0.0.1:5100`) — Built **once**; reads `/assets/config.json` at runtime.
- **Nginx Reverse Proxy** (Host port `80`) — Routes `/`, `/api/catalog/`, and `/api/orders`.

## Quick Local Verification
```powershell
dotnet test tests/TicketFlow.UnitTests/TicketFlow.UnitTests.csproj
docker compose -f deploy/docker-compose.local.yml up --build
```
Then open `http://localhost:5100` (or probe `http://localhost:5001/health/ready` and `http://localhost:5002/health/ready`).

See [LAB-GUIDE.md](LAB-GUIDE.md), [PREREQUISITES.md](PREREQUISITES.md), and [LESSON-CONTEXT.md](LESSON-CONTEXT.md) to begin Milestone 1.
