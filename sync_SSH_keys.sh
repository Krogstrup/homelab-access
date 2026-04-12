#!/bin/bash
set -euo pipefail

TARGET_USER="${TARGET_USER:-$(whoami)}"
TARGET_HOME="$(getent passwd "${TARGET_USER}" | cut -d: -f6)"
[ -n "${TARGET_HOME}" ] || { echo "Unable to determine home for ${TARGET_USER}"; exit 1; }

AUTH_DIR="${TARGET_HOME}/.ssh"
AUTH_KEYS="${AUTH_DIR}/authorized_keys"
GH_USER="krogstrup"
ALLOW_URL="https://raw.githubusercontent.com/${GH_USER}/homelab-access/main/allowed_keys.txt"
LOCK_FILE="/tmp/sync-ssh-keys.lock"

exec 9>"${LOCK_FILE}"
flock -n 9 || {
  logger -t sync-ssh-keys "Another sync is already running; skipping"
  exit 0
}

TMP_KEYS="$(mktemp)"
TMP_ALLOW="$(mktemp)"
TMP_ALLOW_CLEAN="$(mktemp)"
TMP_NEW_KEYS="$(mktemp)"
trap 'rm -f "${TMP_KEYS}" "${TMP_ALLOW}" "${TMP_ALLOW_CLEAN}" "${TMP_NEW_KEYS}"' EXIT

retry_curl() {
  local url="$1"
  local output="$2"
  local attempt=0
  local max_attempts=5
  while [ "${attempt}" -lt "${max_attempts}" ]; do
    if curl --proto '=https' --tlsv1.2 --fail --silent --show-error \
      --connect-timeout 5 --max-time 20 \
      "${url}" > "${output}"; then
      return 0
    fi
    attempt=$((attempt + 1))
    sleep $((attempt * 2))
  done
  return 1
}

retry_curl "https://github.com/${GH_USER}.keys" "${TMP_KEYS}" || {
  logger -t sync-ssh-keys "Failed to fetch GitHub keys; leaving existing authorized_keys unchanged"
  exit 1
}

retry_curl "${ALLOW_URL}" "${TMP_ALLOW}" || {
  logger -t sync-ssh-keys "Failed to fetch allow-list; leaving existing authorized_keys unchanged"
  exit 1
}

grep -Ev '^[[:space:]]*(#|$)' "${TMP_ALLOW}" | sort -u > "${TMP_ALLOW_CLEAN}" || true

if [ ! -s "${TMP_KEYS}" ]; then
  logger -t sync-ssh-keys "GitHub returned no keys; leaving existing authorized_keys unchanged"
  exit 1
fi

if [ ! -s "${TMP_ALLOW_CLEAN}" ]; then
  logger -t sync-ssh-keys "Allow-list is empty/invalid; leaving existing authorized_keys unchanged"
  exit 1
fi

while IFS= read -r key_line; do
  [ -n "${key_line}" ] || continue
  fp_line="$(printf '%s\n' "${key_line}" | ssh-keygen -lf - 2>/dev/null || true)"
  [ -n "${fp_line}" ] || continue

  fingerprint="$(printf '%s\n' "${fp_line}" | awk '{print $2}')"
  fingerprint="${fingerprint#SHA256:}"
  [ -n "${fingerprint}" ] || continue

  if grep -qxF "${fingerprint}" "${TMP_ALLOW_CLEAN}"; then
    printf '%s\n' "${key_line}" >> "${TMP_NEW_KEYS}"
  fi
done < "${TMP_KEYS}"

if [ ! -s "${TMP_NEW_KEYS}" ]; then
  logger -t sync-ssh-keys "No valid keys after local fingerprint validation; refusing to replace existing authorized_keys"
  exit 1
fi

install -d -m 0700 "${AUTH_DIR}"
install -m 0600 "${TMP_NEW_KEYS}" "${AUTH_KEYS}.new"
mv -f "${AUTH_KEYS}.new" "${AUTH_KEYS}"

logger -t sync-ssh-keys "authorized_keys updated successfully"
