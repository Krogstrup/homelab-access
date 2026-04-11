# ⚙️ Setup Guide

## 1. Add SSH Keys to GitHub

Go to:

https://github.com/settings/keys

Add your public keys.

---

## 2. Get Key Fingerprint

```bash
ssh-keygen -lf <key>.pub
```

---

## 3. Add to Allow List

Edit:

allowed_keys.txt

---

## 4. Deploy Script to VM

Copy:

sync_SSH_keys.sh

---

## 5. Run Script

```bash
./sync_SSH_keys.sh
```

---

## 6. Automate

```bash
crontab -e
```

Add:

```cron
*/15 * * * * /usr/local/bin/sync_SSH_keys.sh
```
