#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Lesson 04 — Reference VPS Hardening Script (Run ONCE as root/sudo on VPS)
# ==============================================================================
# Applies CD Ch.10 pp. 270–273 principles:
#   - Dedicated least-privilege 'deployer' user (NO root in CD workflows)
#   - Scoped sudoers allowing ONLY `nginx -t` and `systemctl reload nginx`
#   - UFW firewall allowing ONLY SSH (22), HTTP (80), HTTPS (443)
#   - Prepared /opt/ticketflow directory ownership
# ==============================================================================

DEPLOY_USER="${1:-deployer}"

if [[ $EUID -ne 0 ]]; then
  echo "Run this hardening script with sudo/root once during VPS provisioning." >&2
  exit 1
fi

if ! id -u "$DEPLOY_USER" >/dev/null 2>&1; then
  useradd -m -s /bin/bash "$DEPLOY_USER"
  echo "Created user: $DEPLOY_USER"
fi

usermod -aG docker "$DEPLOY_USER"

mkdir -p /opt/ticketflow/releases /opt/ticketflow/logs /home/"$DEPLOY_USER"/.ssh
chown -R "$DEPLOY_USER":"$DEPLOY_USER" /opt/ticketflow /home/"$DEPLOY_USER"/.ssh
chmod 700 /home/"$DEPLOY_USER"/.ssh

# Least-privilege sudoers: ONLY validate and reload Nginx (NO restart, NO shell!)
cat <<EOF > /etc/sudoers.d/ticketflow-deployer
${DEPLOY_USER} ALL=(root) NOPASSWD: /usr/sbin/nginx -t, /usr/bin/systemctl reload nginx
EOF
chmod 440 /etc/sudoers.d/ticketflow-deployer
visudo -cf /etc/sudoers.d/ticketflow-deployer

# Firewall lockdown (keep 5001/5002/5100 bound to 127.0.0.1 only)
if command -v ufw >/dev/null 2>&1; then
  ufw allow 22/tcp
  ufw allow 80/tcp
  ufw allow 443/tcp
  ufw --force enable
  ufw status verbose
fi

echo "==> Hardening complete for user '${DEPLOY_USER}'."
echo "==> Next: add your Ed25519 PUBLIC key to /home/${DEPLOY_USER}/.ssh/authorized_keys (chmod 600)."
