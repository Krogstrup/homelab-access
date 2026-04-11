# homelab-access

Centralized SSH access control for my homelab.

## Overview

This repository defines which SSH keys are allowed to access my virtual machines.

- GitHub is used as the source of all public SSH keys (identity)
- This repo defines which keys are allowed via fingerprints (authorization)
- VMs automatically sync and enforce access using a scheduled script

## How it works

1. All SSH keys are stored in GitHub:
   https://github.com/<your-username>.keys

2. This repository contains:
   - allowed_keys.txt → list of approved key fingerprints

3. Each VM:
   - fetches keys from GitHub
   - filters them using this allow-list
   - updates authorized_keys automatically

## Access control

- Add a device:
  - Add SSH key to GitHub
  - Add fingerprint to allowed_keys.txt

- Remove access:
  - Remove fingerprint from allowed_keys.txt

Changes propagate automatically to all VMs.

## Design goals

- Simple
- Fully automated
- No per-VM configuration
- Centralized control
