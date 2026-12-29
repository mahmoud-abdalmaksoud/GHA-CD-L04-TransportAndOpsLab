# Lesson 04 Troubleshooting Guide

- **GHCR pull returns `denied` on VPS:** Ensure packages in GitHub Packages are set to Public (for disposable training repos) or pass a scoped `read:packages` token during deploy.
- **`jq: command not found` on VPS:** Install `sudo apt-get update && sudo apt-get install -y jq`.
- **`gh: command not found` on Self-Hosted Runner:** Install GitHub CLI on Staging VPS (`sudo apt-get install -y gh`) before running Milestone 2.
- **Nginx returns `502 Bad Gateway`:** Verify `docker compose -p ticketflow ps` and probe `curl -s http://127.0.0.1:5001/health/ready` and `http://127.0.0.1:5002/health/ready`.
- **Self-Hosted Runner stuck in `Queued`:** Check `sudo systemctl status actions.runner.*` and verify the exact runner labels match `runs-on: [self-hosted, linux, staging-vps]`.
