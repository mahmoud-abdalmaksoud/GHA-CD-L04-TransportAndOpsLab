#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Lesson 04 — Atomic Versioned Release Script (STARTER SKELETON)
# ==============================================================================
# Usage:
#   ./atomic-release.sh <RELEASE_TAG> <MANIFEST_PATH> <COMPOSE_PATH> <CONFIG_JSON_PATH> <ENVIRONMENT_NAME>
#
# Expected VPS directory layout (CD Ch.10 pp. 270–271: Don't Delete Old Files):
#   /opt/ticketflow/
#     ├── releases/
#     │   ├── v1.0.0/
#     │   ├── v1.0.1/
#     │   └── v1.0.2/
#     ├── current -> /opt/ticketflow/releases/v1.0.2   (atomic symlink via ln -sfn)
#     └── logs/
#         └── deployments.log
# ==============================================================================

RELEASE_TAG="${1:?RELEASE_TAG is required}"
MANIFEST_PATH="${2:?MANIFEST_PATH is required}"
COMPOSE_PATH="${3:?COMPOSE_PATH is required}"
CONFIG_JSON_PATH="${4:?CONFIG_JSON_PATH is required}"
ENVIRONMENT_NAME="${5:-STAGING}"

BASE_DIR="/opt/ticketflow"
RELEASE_DIR="${BASE_DIR}/releases/${RELEASE_TAG}"
CURRENT_LINK="${BASE_DIR}/current"
LOG_FILE="${BASE_DIR}/logs/deployments.log"
KEEP_RELEASES=5

echo "==> Starting atomic release for ${RELEASE_TAG} (${ENVIRONMENT_NAME})"

# TODO 1: Create ${RELEASE_DIR}/config and ${BASE_DIR}/logs safely.
#         Copy ${COMPOSE_PATH} -> ${RELEASE_DIR}/docker-compose.deploy.yml
#         Copy ${MANIFEST_PATH} -> ${RELEASE_DIR}/release-manifest.json
#         Copy ${CONFIG_JSON_PATH} -> ${RELEASE_DIR}/config/config.json

# TODO 2: Parse CATALOG_IMAGE, ORDERING_IMAGE, WEB_IMAGE, and GIT_SHA
#         from ${RELEASE_DIR}/release-manifest.json using jq, and write a clean
#         ${RELEASE_DIR}/.env file (with ENVIRONMENT_NAME and RELEASE_TAG).

# TODO 3: Pull immutable images and start services with a fixed Compose project name
#         (e.g., docker compose -p ticketflow --env-file "${RELEASE_DIR}/.env" -f "${RELEASE_DIR}/docker-compose.deploy.yml" up -d --remove-orphans).

# TODO 4: Run a bounded readiness check against both:
#           http://127.0.0.1:5001/health/ready
#           http://127.0.0.1:5002/health/ready
#         Fail immediately (non-zero exit) if either does not become Healthy within timeout!
#         (CRITICAL: Do NOT update the 'current' symlink if verification fails!)

# TODO 5: Atomically update ${CURRENT_LINK} to point to ${RELEASE_DIR} using `ln -sfn`.
#         Verify Nginx syntax (`sudo /usr/sbin/nginx -t`) and reload (`sudo /usr/bin/systemctl reload nginx`).

# TODO 6: Append an audit line to ${LOG_FILE} with UTC timestamp, RELEASE_TAG, GIT_SHA,
#         ENVIRONMENT_NAME, and operator/transport mode.

# TODO 7: Prune old directories under ${BASE_DIR}/releases/ keeping only the latest
#         ${KEEP_RELEASES} releases AND ensuring the active target of ${CURRENT_LINK} is NEVER deleted!

echo "ERROR: atomic-release.sh TODOs are not yet implemented." >&2
exit 1
