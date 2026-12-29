# Lesson 04 Lab Guide — Transport & Server Ops

## Milestones
1. **Milestone 1 (Push Model — Hardened SSH + Atomic Versioned Dirs & Orchestration):**
   - Run `deploy/scripts/harden-vps-deployer.sh` on Staging VPS (verify `sudo -l` allows ONLY `nginx -t` and `systemctl reload nginx`).
   - Add Docker `healthcheck` and `depends_on: condition: service_healthy` in `deploy/docker-compose.deploy.yml`.
   - Complete all 7 TODOs in `deploy/scripts/atomic-release.sh`.
   - Complete `.github/workflows/cd-ssh-versioned.yml` and deploy 3 consecutive releases (`v1.0.0`, `v1.0.1`, `v1.0.2`).
2. **Milestone 2 (Pull Model — Self-Hosted Runner on Staging VPS — GHA §9.3.1):**
   - Follow `deploy/scripts/setup-selfhosted-runner.md` to install the runner as a `systemd` service under `deployer`.
   - Create GitHub Environment `staging-selfhosted` with **Required Reviewers**.
   - Complete `.github/workflows/cd-selfhosted-runner.yml` and deploy `v1.0.2` via Pull Model.

## Experiments to Complete
- **EXP-L04-01:** Compare queue time, transfer time, secret count, and attack surface between SSH Push and Self-Hosted Pull.
- **EXP-L04-02:** Prove Workspace Pollution on a persistent Self-Hosted Runner vs. ephemeral GitHub-Hosted Runner.

## Controlled Failure Scenarios (Do Not Skip!)
- **FAIL-L04-01:** Stop the runner `systemd` service and observe indefinite queueing.
- **FAIL-L04-02:** Set `CATALOG_STARTUP_DELAY_SECONDS=15` without `service_healthy` and observe OrderingApi startup failure.
- **FAIL-L04-03:** Attempt an unauthorized `sudo systemctl restart nginx` as `deployer` and verify least-privilege rejection.
