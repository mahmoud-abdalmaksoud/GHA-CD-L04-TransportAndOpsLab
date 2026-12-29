# Lesson 04 Context

- **Lesson ID:** L04 — Deployment Transport & Server Ops: Hardened SSH & Symlinks vs. Self-Hosted Runners
- **Sources:** *GitHub Actions in Action* §9.3.1 (p. 178) & *Continuous Delivery* Ch. 10 (Orchestration p. 258; Tips & Tricks pp. 270–273).
- **Goal:** Master Push (Hardened SSH + Atomic Versioned Dirs/Symlinks) vs. Pull (Self-Hosted Runner on VPS), multi-service `service_healthy` orchestration, and least-privilege VPS lockdown.
- **Mastery Threshold:** 85% + zero critical security violations (no `root` SSH, no `NOPASSWD: ALL`, no `pull_request` on Self-Hosted Runner in a Public Repo).
