# 🔄 Usage

## Grant Access

1. Add SSH key to GitHub
2. Add fingerprint to allowed_keys.txt
3. Wait for sync

---

## Revoke Access

1. Remove fingerprint from allowed_keys.txt
2. Wait for sync

---

## Verify

```bash
cat ~/.ssh/authorized_keys
```
