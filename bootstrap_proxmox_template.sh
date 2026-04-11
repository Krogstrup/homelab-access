#!/bin/bash
set -euo pipefail

USER_NAME="debian"
REPO_OWNER="Krogstrup"
REPO_NAME="homelab-access"
SCRIPT_URL="https://raw.githubusercontent.com/${REPO_OWNER}/${REPO_NAME}/main/sync_SSH_keys.sh"
SCRIPT_PATH="/usr/local/bin/sync_SSH_keys.sh"
CRON_FILE="/etc/cron.d/sync-ssh-keys"

if [[ "$(id -u)" -ne 0 ]]; then
  echo "Run this script as root."
  exit 1
fi

if ! id "$USER_NAME" >/dev/null 2>&1; then
  echo "User '$USER_NAME' does not exist. Adjust USER_NAME in the script if needed."
  exit 1
fi

apt-get update
apt-get install -y curl openssh-client

curl -fsSL "$SCRIPT_URL" -o "$SCRIPT_PATH"
chmod 755 "$SCRIPT_PATH"

cat > "$CRON_FILE" <<EOF
*/15 * * * * root $SCRIPT_PATH
EOF
chmod 644 "$CRON_FILE"

$SCRIPT_PATH

echo "Bootstrap completed. SSH key sync installed at $SCRIPT_PATH and scheduled via $CRON_FILE."
