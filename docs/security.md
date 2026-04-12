# 🔒 Security

## Baseline hardening

- SSH is key-only from first boot (`PasswordAuthentication no`).
- Root SSH login is disabled from first boot (`PermitRootLogin no`).
- Root account is locked by default.
- `nftables` default policy is deny, with explicit SSH allow rule.
- `fail2ban` uses the nftables backend (`nftables-multiport`).

## Trust model

- **Identity source:** GitHub public keys endpoint.
- **Authorization source:** `allowed_keys.txt` fingerprint allow-list.
- **Enforcement point:** local VM key sync script.
- External data is treated as untrusted until local fingerprint validation succeeds.

## Safety guarantees

- Existing `authorized_keys` is never removed unless a non-empty validated replacement is produced.
- Empty or invalid fetches fail closed (no destructive overwrite).
- Sync is lock-protected to avoid race conditions.
- First-boot convergence writes a persistent marker so it runs once successfully.

## Break-glass (Proxmox console)

- Use `sudo /usr/local/sbin/proxmox-breakglass-root activate` from `qm terminal`.
- Activation is rejected from SSH sessions (console-only enforcement).
- Generates an ephemeral root password on demand.
- Password expires automatically (root relocked after TTL).
- Root is relocked at every boot by a dedicated systemd service.
- All actions are logged to journal/syslog (`breakglass-root` tag).
- Does not weaken remote SSH policy (root SSH remains disabled).
