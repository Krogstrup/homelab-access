# 🏗️ Architecture

## Overview

This system separates identity from authorization:

- **Identity** → GitHub
- **Authorization** → this repository

## Flow

```text
GitHub (public keys)
        ↓
https://github.com/<user>.keys
        ↓
VM sync script
        ↓
allowed_keys.txt (this repo)
        ↓
authorized_keys (VM)
```

## Components

### GitHub
Stores all public SSH keys.

### allowed_keys.txt
Defines which keys are allowed by fingerprint.

### sync_SSH_keys.sh
Fetches GitHub keys, filters them against the allow-list, and updates `authorized_keys`.

## Benefits

- Centralized control
- No per-VM key management
- Fast access revocation
- Clean separation of identity and authorization
