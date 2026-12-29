# Lesson 04 Prerequisites

## Local Machine
- `.NET 10 SDK`
- `Docker Desktop` (optional for local compose testing)
- `Git` & `GitHub CLI (gh)`

## Staging VPS (Ubuntu 22.04/24.04)
- Docker Engine + Docker Compose v2 + Nginx + `jq` + `curl` + `gh` CLI (needed for Milestone 2 Self-Hosted Runner).
- Dedicated non-root `deployer` user hardened via `deploy/scripts/harden-vps-deployer.sh`.
- Ed25519 SSH key pair dedicated to Staging VPS.

## GitHub Public Disposable Repository Settings
Create two Environments:
1. **`staging`** — Secrets: `VPS_SSH_KEY`; Variables: `VPS_HOST`, `VPS_USER` (`deployer`), `VPS_KNOWN_HOSTS`, `APP_PUBLIC_URL`.
2. **`staging-selfhosted`** — Enable **Required Reviewers** (mandatory security guardrail on a Public Repo!).
