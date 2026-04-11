#!/bin/bash

USER=$(whoami)
GH_USER="krogstrup"
ALLOW_URL="https://raw.githubusercontent.com/$GH_USER/homelab-access/main/allowed_keys.txt"

AUTH_KEYS="/home/$USER/.ssh/authorized_keys"

TMP_KEYS=$(mktemp)
TMP_ALLOW=$(mktemp)

# Cleanup on exit
trap 'rm -f "$TMP_KEYS" "$TMP_ALLOW"' EXIT

# Fetch data
curl -s https://github.com/$GH_USER.keys > "$TMP_KEYS"
curl -s "$ALLOW_URL" > "$TMP_ALLOW"

# Fail-safe checks
if [ ! -s "$TMP_ALLOW" ]; then
    echo "Allow list empty - aborting"
    exit 1
fi

if [ ! -s "$TMP_KEYS" ]; then
    echo "GitHub keys fetch failed - aborting"
    exit 1
fi

# Prepare SSH dir
mkdir -p /home/$USER/.ssh
chmod 700 /home/$USER/.ssh

> "$AUTH_KEYS"

while read -r key; do
    fp=$(echo "$key" | ssh-keygen -lf - | awk '{print $2}' | cut -d: -f2)

    if grep -qx "$fp" "$TMP_ALLOW"; then
        echo "$key" >> "$AUTH_KEYS"
    fi
done < "$TMP_KEYS"

chown $USER:$USER "$AUTH_KEYS"
chmod 600 "$AUTH_KEYS"

logger "SSH key sync completed"
