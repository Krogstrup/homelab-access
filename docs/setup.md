# ⚙️ Setup Guide

## 1. Add SSH Keys to GitHub

Go to:

https://github.com/settings/keys

Add your public keys.

## 2. Get key fingerprint

```bash
ssh-keygen -lf <key>.pub
```

Use the SHA256 fingerprint value (without the `SHA256:` prefix).

## 3. Add to allow-list

Edit `allowed_keys.txt` and add the approved fingerprint.

## 4. Deploy sync script

```bash
sudo install -m 0755 sync_SSH_keys.sh /usr/local/bin/sync_SSH_keys.sh
```

## 5. Run once

```bash
sudo /usr/local/bin/sync_SSH_keys.sh
```

## 6. Automate with systemd timer

```bash
sudo cp debian-template-v1.yaml /var/lib/cloud/seed/nocloud/user-data
```

Cloud-init writes and enables `sync-ssh-keys.timer` (`OnUnitActiveSec=15min`).
