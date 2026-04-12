# homelab-access

Centralized SSH access control for homelab VMs, with a hardened cloud-init template for Proxmox.

## Overview

This repository keeps identity and authorization separate:

- **Identity:** GitHub public keys (`https://github.com/<user>.keys`)
- **Authorization:** local fingerprint allow-list (`allowed_keys.txt`)
- **Enforcement:** VM-local sync script updates `authorized_keys`

## Security properties

- SSH is key-only from first boot.
- Root SSH login is disabled from first boot.
- Root account is locked by default.
- Invalid/empty remote data cannot wipe existing authorized access.
- nftables + fail2ban are aligned (fail2ban bans via nftables).

## Break-glass model (Proxmox)

A console-only recovery path is included:

```bash
sudo /usr/local/sbin/proxmox-breakglass-root activate
```

- Generates a temporary root password.
- Rejects activation from SSH sessions (console-only).
- Logs the action in journal/syslog.
- Automatically relocks root after timeout and on every boot.
