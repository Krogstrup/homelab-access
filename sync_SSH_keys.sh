#!/bin/bash
# Sync approved public keys, including the dedicated Warpgate identity.
set -euo pipefail
umask 077

TARGET_USER="${1:-${TARGET_USER:-admin}}"
[[ "$TARGET_USER" =~ ^[a-zA-Z_][a-zA-Z0-9_-]*$ ]] || exit 1
[[ $EUID -eq 0 ]] || { echo "Run as root, specifying the target account"; exit 1; }
entry="$(getent passwd "$TARGET_USER")" || { echo "Unknown account: $TARGET_USER"; exit 1; }
IFS=: read -r name _ uid gid _ home shell <<< "$entry"
[[ "$home" == /* && "$home" != / && -d "$home" ]] || exit 1
case "$shell" in */nologin|*/false) echo "Account cannot log in"; exit 1;; esac
AUTH_DIR="$home/.ssh"
AUTH_KEYS="$AUTH_DIR/authorized_keys"
# Proxmox shares root's authorized_keys across the cluster. Never replace it.
if [[ "$TARGET_USER" == root ]]; then
  command -v pveversion >/dev/null || { echo "Root sync supported only on Proxmox"; exit 1; }
  AUTH_KEYS="$AUTH_DIR/authorized_keys2"
  effective="$(sshd -T -C user=root,host=jump01.mkrogstrup.dk,addr=10.27.57.211)"
  awk '$1=="authorizedkeysfile"{for(i=2;i<=NF;i++) if($i==".ssh/authorized_keys2" || $i=="%h/.ssh/authorized_keys2") found=1} END{exit !found}' <<< "$effective" || {
    echo "Proxmox root authorized_keys2 is not configured; no change"; exit 1;
  }
fi
[[ ! -L "$AUTH_DIR" && ! -L "$AUTH_KEYS" ]] || { echo "Refusing to overwrite symlink"; exit 1; }

GH_USER=krogstrup
BASE="https://raw.githubusercontent.com/$GH_USER/homelab-access/main"
WARPGATE_SOURCE=10.27.57.211
INCLUDE_WARPGATE="${INCLUDE_WARPGATE:-yes}"
if [[ "$(hostname -s)" == jump01 ]]; then INCLUDE_WARPGATE=no; fi
[[ "$INCLUDE_WARPGATE" == yes || "$INCLUDE_WARPGATE" == no ]] || exit 1
STATE_DIR="/var/lib/homelab-access/$TARGET_USER"
install -d -m 0700 /var/lib/homelab-access "$STATE_DIR"
mkdir -p /run/lock
exec 9>"/run/lock/homelab-access-$TARGET_USER.lock"
flock -n 9 || exit 0
tmp="$(mktemp -d)"
newfile=""
trap 'rm -rf "$tmp"; if [[ -n "$newfile" ]]; then rm -f "$newfile"; fi' EXIT
fetch() {
  curl --proto '=https' --tlsv1.2 --fail --silent --show-error \
    --connect-timeout 5 --max-time 20 --retry 3 --retry-delay 2 "$1" -o "$2"
}
fingerprint() {
  printf '%s\n' "$1" | ssh-keygen -lf - 2>/dev/null | awk '{sub(/^SHA256:/,"",$2); print $2}'
}

fetch "https://github.com/$GH_USER.keys" "$tmp/profile"
fetch "$BASE/allowed_keys.txt" "$tmp/allow"
fetch "$BASE/warpgate-ed25519.pub" "$tmp/warpgate"
grep -Ev '^[[:space:]]*(#|$)' "$tmp/allow" | tr -d '\r' | sort -u > "$tmp/allow.clean"
[[ -s "$tmp/profile" && -s "$tmp/allow.clean" ]] || exit 1

# Only accept one plain Ed25519 public key from the dedicated identity file.
mapfile -t wg < <(grep -v '^[[:space:]]*$' "$tmp/warpgate")
[[ ${#wg[@]} -eq 1 && "${wg[0]}" == ssh-ed25519\ * ]] || { echo "Invalid Warpgate public key file"; exit 1; }
wg_fp="$(fingerprint "${wg[0]}")"
[[ -n "$wg_fp" ]] || exit 1

: > "$tmp/approved"
while IFS= read -r key || [[ -n "$key" ]]; do
  [[ -n "$key" ]] || continue
  fp="$(fingerprint "$key" || true)"
  [[ -n "$fp" && "$fp" != "$wg_fp" ]] || continue
  if grep -qxF "$fp" "$tmp/allow.clean"; then
    printf '%s\n' "$key" >> "$tmp/approved"
  fi
done < "$tmp/profile"

# Never replace a working key file with one lacking a personal recovery key.
[[ -s "$tmp/approved" ]] || { echo "No approved personal keys; retaining existing access"; exit 1; }
if [[ "$INCLUDE_WARPGATE" == yes ]] && grep -qxF "$wg_fp" "$tmp/allow.clean"; then
  printf 'from="%s",restrict,pty %s\n' "$WARPGATE_SOURCE" "${wg[0]}" >> "$tmp/approved"
fi
sort -u "$tmp/approved" -o "$tmp/approved"

install -d -m 0700 -o "$uid" -g "$gid" "$AUTH_DIR"
# Preserve the original file once for console recovery, including custom keys.
if [[ ! -e "$STATE_DIR/initial-backup.done" ]]; then
  if [[ -f "$AUTH_KEYS" ]]; then cp -a "$AUTH_KEYS" "$STATE_DIR/authorized_keys.before"; fi
  touch "$STATE_DIR/initial-backup.done"
fi
newfile="$(mktemp "$AUTH_DIR/.homelab-keys.XXXXXX")"
install -m 0600 -o "$uid" -g "$gid" "$tmp/approved" "$newfile"
mv -f "$newfile" "$AUTH_KEYS"
newfile=""
date -u +%FT%TZ > "$STATE_DIR/last_sync_utc"
logger -t sync-ssh-keys "Updated $TARGET_USER keys in $AUTH_KEYS"
echo "Updated $TARGET_USER keys in $AUTH_KEYS"
