#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Lesson 04 — Atomic Versioned Release Script (Milestone 1)
# ==============================================================================
# Usage:
#   ./atomic-release.sh <RELEASE_TAG> <MANIFEST_PATH> <COMPOSE_PATH> <CONFIG_JSON_PATH> <ENVIRONMENT_NAME> [TRANSPORT_MODE]
# ==============================================================================

RELEASE_TAG="${1:?RELEASE_TAG is required}"
MANIFEST_PATH="${2:?MANIFEST_PATH is required}"
COMPOSE_PATH="${3:?COMPOSE_PATH is required}"
CONFIG_JSON_PATH="${4:?CONFIG_JSON_PATH is required}"
ENVIRONMENT_NAME="${5:-STAGING}"
TRANSPORT_MODE="${6:-ssh-push}"

BASE_DIR="/opt/ticketflow"
RELEASE_DIR="${BASE_DIR}/releases/${RELEASE_TAG}"
CURRENT_LINK="${BASE_DIR}/current"
LOG_FILE="${BASE_DIR}/logs/deployments.log"
KEEP_RELEASES=5

echo "==> Starting atomic release for ${RELEASE_TAG} (${ENVIRONMENT_NAME}) via ${TRANSPORT_MODE}"

# 1. Prepare versioned release directory & copy immutable release assets
mkdir -p "${RELEASE_DIR}/config" "${BASE_DIR}/logs"
cp "${COMPOSE_PATH}" "${RELEASE_DIR}/docker-compose.deploy.yml"
cp "${MANIFEST_PATH}" "${RELEASE_DIR}/release-manifest.json"
cp "${CONFIG_JSON_PATH}" "${RELEASE_DIR}/config/config.json"
chmod 0755 "${RELEASE_DIR}/config"
chmod 0644 "${RELEASE_DIR}/config/config.json"

# 2. Parse immutable image digests and GIT_SHA using jq
CATALOG_IMAGE=$(jq -r '.images.catalog' "${RELEASE_DIR}/release-manifest.json")
ORDERING_IMAGE=$(jq -r '.images.ordering' "${RELEASE_DIR}/release-manifest.json")
WEB_IMAGE=$(jq -r '.images.web' "${RELEASE_DIR}/release-manifest.json")
GIT_SHA=$(jq -r '.gitSha' "${RELEASE_DIR}/release-manifest.json")

for var_name in CATALOG_IMAGE ORDERING_IMAGE WEB_IMAGE GIT_SHA; do
  if [[ -z "${!var_name}" || "${!var_name}" == "null" ]]; then
    echo "ERROR: Missing required field '${var_name}' in ${RELEASE_DIR}/release-manifest.json" >&2
    exit 1
  fi
done

cat <<EOF > "${RELEASE_DIR}/.env"
RELEASE_TAG=${RELEASE_TAG}
GIT_SHA=${GIT_SHA}
ENVIRONMENT_NAME=${ENVIRONMENT_NAME}
CATALOG_IMAGE=${CATALOG_IMAGE}
ORDERING_IMAGE=${ORDERING_IMAGE}
WEB_IMAGE=${WEB_IMAGE}
EOF
chmod 0600 "${RELEASE_DIR}/.env"

# 3. Pull immutable images and orchestrate startup with fixed project name
echo "==> Pulling images and starting Compose stack (project: ticketflow-l04)"
docker compose -p ticketflow-l04 \
  --env-file "${RELEASE_DIR}/.env" \
  -f "${RELEASE_DIR}/docker-compose.deploy.yml" \
  pull

docker compose -p ticketflow-l04 \
  --env-file "${RELEASE_DIR}/.env" \
  -f "${RELEASE_DIR}/docker-compose.deploy.yml" \
  up -d --remove-orphans

# 4. Bounded readiness verification BEFORE touching the 'current' symlink
wait_for_ready() {
  local name="$1"
  local url="$2"
  local max_attempts=30
  local sleep_seconds=2

  echo "==> Waiting for ${name} readiness at ${url} (max ${max_attempts} attempts x ${sleep_seconds}s)"
  for attempt in $(seq 1 "${max_attempts}"); do
    if curl -fsS --max-time 3 "${url}" >/dev/null 2>&1; then
      echo "    [${attempt}/${max_attempts}] ${name} is READY"
      return 0
    fi
    echo "    [${attempt}/${max_attempts}] ${name} not ready yet; retrying in ${sleep_seconds}s..."
    sleep "${sleep_seconds}"
  done

  echo "ERROR: ${name} failed readiness check at ${url} after ${max_attempts} attempts." >&2
  echo "ERROR: Leaving '${CURRENT_LINK}' untouched!" >&2
  return 1
}

wait_for_ready "CatalogApi" "http://127.0.0.1:5001/health/ready"
wait_for_ready "OrderingApi" "http://127.0.0.1:5002/health/ready"

# 5. Atomically flip 'current' symlink (ln -sfn) and validate/reload Nginx
echo "==> Atomically flipping ${CURRENT_LINK} -> ${RELEASE_DIR}"
ln -sfn "${RELEASE_DIR}" "${CURRENT_LINK}"

sudo /usr/sbin/nginx -t
sudo /usr/bin/systemctl reload nginx

# 6. Append structured audit record
UTC_NOW=$(date -u +%Y-%m-%dT%H:%M:%SZ)
OPERATOR="${USER:-unknown}"
echo "${UTC_NOW} | tag=${RELEASE_TAG} | sha=${GIT_SHA} | env=${ENVIRONMENT_NAME} | transport=${TRANSPORT_MODE} | operator=${OPERATOR} | status=SUCCESS" >> "${LOG_FILE}"

# 7. Prune old releases keeping latest ${KEEP_RELEASES} AND never deleting active target
ACTIVE_TARGET="$(readlink -f "${CURRENT_LINK}")"
echo "==> Pruning old releases (keeping latest ${KEEP_RELEASES}, protecting active: ${ACTIVE_TARGET})"

mapfile -t RELEASE_DIRS < <(ls -1dt "${BASE_DIR}/releases"/*/ 2>/dev/null | sed 's:/*$::')
count=0
for dir in "${RELEASE_DIRS[@]}"; do
  count=$((count + 1))
  resolved_dir="$(readlink -f "${dir}")"
  if [[ "${resolved_dir}" == "${ACTIVE_TARGET}" ]]; then
    echo "    [KEEP-ACTIVE] ${dir}"
    continue
  fi
  if [[ "${count}" -le "${KEEP_RELEASES}" ]]; then
    echo "    [KEEP] ${dir}"
  else
    echo "    [PRUNE] ${dir}"
    rm -rf "${dir}"
  fi
done

echo "==> Atomic release ${RELEASE_TAG} complete! current -> $(readlink -f "${CURRENT_LINK}")"
