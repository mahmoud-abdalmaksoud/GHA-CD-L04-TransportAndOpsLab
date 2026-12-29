# Installing & Securing a Self-Hosted GitHub Actions Runner on Staging VPS (GHA §9.3.1)

> **CRITICAL PUBLIC REPOSITORY SECURITY WARNING:**
> Never attach a Self-Hosted Runner to a **Public** repository that runs workflows on `pull_request` or `pull_request_target`! Any external user could fork the repo, open a PR, and execute arbitrary code on your VPS.
>
> In Lesson 04, we neutralize this risk by:
> 1. Running the runner ONLY on **Staging VPS** under a dedicated non-root user (`gha-runner` or `deployer`).
> 2. Using `cd-selfhosted-runner.yml` triggered **EXCLUSIVELY** by `workflow_dispatch` (never `pull_request`).
> 3. Protecting the job behind a GitHub Environment (`staging-selfhosted`) with **Required Reviewers** enabled.
> 4. Unregistering and stopping the runner after completing Lesson 04 experiments if you choose Push (SSH) as your default.

## Step 1 — Create Runner Directory on Staging VPS
```bash
sudo mkdir -p /opt/actions-runner
sudo chown deployer:deployer /opt/actions-runner
cd /opt/actions-runner
```

## Step 2 — Download Latest Linux x64 Runner
Go to your GitHub Repository:
`Settings -> Actions -> Runners -> New self-hosted runner -> Linux (x64)`
Run the exact `curl` and `tar` commands shown by GitHub (with SHA256 verification).

## Step 3 — Configure with Custom Labels
```bash
./config.sh \
  --url https://github.com/<YOUR_USER>/<YOUR_REPO> \
  --token <REGISTRATION_TOKEN_FROM_GITHUB_UI> \
  --name staging-vps-runner \
  --labels staging-vps \
  --work _work
```

## Step 4 — Install & Start as a `systemd` Service
```bash
sudo ./svc.sh install deployer
sudo ./svc.sh start
sudo ./svc.sh status
```

## Step 5 — Verify Outbound-Only Operation
Check `Settings -> Actions -> Runners`: `staging-vps-runner` should appear as **Idle (green)** with labels `self-hosted, Linux, X64, staging-vps`. Notice that **no inbound port** was opened on your VPS firewall for GitHub!

## Step 6 — Safe Teardown After Lesson 04 (Optional)
```bash
cd /opt/actions-runner
sudo ./svc.sh stop
sudo ./svc.sh uninstall
./config.sh remove --token <REMOVAL_TOKEN_FROM_GITHUB_UI>
```
