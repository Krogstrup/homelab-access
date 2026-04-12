# 🧱 Debian Cloud-Init Template (Proxmox) – Step-by-Step

---

## 1) Download Debian cloud image

```bash
wget https://cloud.debian.org/images/cloud/bookworm/latest/debian-12-genericcloud-amd64.qcow2
```

---

## 2) Create VM

```bash
qm create 9100 \
  --name debian-template \
  --memory 2048 \
  --cores 2 \
  --net0 virtio,bridge=vmbr0
```

---

## 3) Import disk

```bash
qm importdisk 9100 debian-12-genericcloud-amd64.qcow2 local-lvm
```

---

## 4) Attach disk + cloud-init

```bash
qm set 9100 --scsihw virtio-scsi-pci --scsi0 local-lvm:vm-9100-disk-0
qm set 9100 --ide2 local-lvm:cloudinit
qm set 9100 --boot order=scsi0
qm set 9100 --serial0 socket --vga serial0
```

---

## 5) Resize disk

```bash
qm resize 9100 scsi0 20G
```

---

## 6) Add cloud-init config

Create file:

```bash
nano /var/lib/vz/snippets/debian-template.yaml
```

Paste your final config.

Attach it:

```bash
qm set 9100 --cicustom "user=local:snippets/debian-template-v1.yaml"
```

---

## 7) Set cloud-init basics

```bash
qm set 9100 --ciuser admin
qm set 9100 --ipconfig0 ip=dhcp
```

Optional fallback SSH key:

```bash
qm set 9100 --sshkey ~/.ssh/id_rsa.pub
```

---

## 8) Enable guest agent (required for break-glass)

```bash
qm set 9100 --agent enabled=1
```

---

## 9) First boot (initialization)

```bash
qm start 9100
```

Wait ~1–2 minutes.

---

## 10) Verify (optional but recommended)

From host:

```bash
qm agent 9100 ping
```

Inside VM (console):

```bash
systemctl status qemu-guest-agent
```

---

## 11) Stop and convert to template

```bash
qm stop 9100
qm template 9100
```

---

# 🚀 Deploy new VM

```bash
qm clone 9100 200 --name debian-vm
qm set 200 --ipconfig0 ip=dhcp
qm start 200
```

---

# 🔐 Break-glass (Emergency Root Access)

⚠️ This ONLY works from the Proxmox host.

## Step 1 – Inject token

```bash
qm guest exec 200 -- bash -c "echo ALLOW_BREAKGLASS > /run/proxmox-breakglass.token"
```

## Step 2 – Activate root access

```bash
qm guest exec 200 -- bash -c "sudo /usr/local/sbin/proxmox-breakglass-root activate"
```

## Step 3 – Get password

Output will show:

```
[BREAKGLASS] Root password valid for 15 minutes:
<password>
```

## Step 4 – Login

* Console: Proxmox
* Username: `root`
* Password: *(from above)*

## Step 5 – Auto-expiry

After 15 minutes:

* Root account is automatically locked again

---

# 🧪 Troubleshooting

## Check cloud-init

```bash
journalctl -u cloud-init
```

## Check SSH key sync

```bash
systemctl status sync-ssh-keys.timer
```

## Check guest agent

```bash
qm agent 200 ping
```

## Check break-glass status

```bash
qm guest exec 200 -- bash -c "sudo /usr/local/sbin/proxmox-breakglass-root status"
```

---

# ✅ Final result

You now have:

* Hardened Debian template
* SSH key-only access (GitHub + allow-list)
* Auto-rotating keys
* Firewall + fail2ban
* Root locked by default
* Break-glass ONLY via Proxmox
* Time-limited emergency root access
