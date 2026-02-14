# oneshotteamspeak

**Deploy a self-hosted TeamSpeak 6 server in one command.** Automated Docker setup with firewall, auto-restart, and optional MariaDB for production use.

```bash
curl -fsSL https://raw.githubusercontent.com/loponai/oneshotteamspeak/main/install.sh | sudo bash
```

> **Prefer to review first?** Download, inspect, then run:
> ```bash
> wget https://raw.githubusercontent.com/loponai/oneshotteamspeak/main/install.sh
> less install.sh
> sudo bash install.sh
> ```

---

## Quick Start (Scala Hosting)

We recommend [Scala Hosting](https://scala.tomspark.tech/) because their self-managed VPS gives you **full root access** out of the box — which is required for our Docker, firewall, and server configurations. KVM virtualization means Docker runs natively with zero issues.

### Step 1: Get a VPS

1. Go to [Scala Hosting Self-Managed VPS](https://scala.tomspark.tech/) — make sure you're on the **Self-Managed** (unmanaged) plans, not the Managed ones
2. Pick **Build #1** (2 cores, 4GB RAM, 50GB NVMe) — $19.95/mo, plenty for a TeamSpeak server (even the max 32 beta slots barely use resources)
3. Under **OS**, select **Rocky Linux 10** (the one **without** SPanel) — this gives you a clean server with nothing to disable later. If you accidentally picked "Rocky Linux 10 with SPanel", see Step 2 to disable it
4. Choose the data center location **closest to your users** for lowest voice latency
5. Complete checkout and wait for your welcome email with your server IP and root password

### Step 2: SSH in (and disable SPanel if needed)

SSH is how you remotely control your server from a terminal. You type commands on your computer and they run on the VPS.

**On Mac/Linux:** Open Terminal (it's built in).

**On Windows:** Open **PowerShell** (search for it in the Start menu) or install [Windows Terminal](https://aka.ms/terminal) from the Microsoft Store.

Then connect to your server. Scala uses **port 6543** for SSH (not the default 22):

```bash
ssh root@YOUR_SERVER_IP -p 6543
```

Replace `YOUR_SERVER_IP` with the IP from your Scala welcome email (e.g. `ssh root@142.248.180.64 -p 6543`).

> **Getting "Connection refused"?** If port 6543 doesn't work, try without `-p 6543` (some Scala plans use the default port 22). Check your welcome email for the correct SSH port.

- It will ask "Are you sure you want to continue connecting?" — type `yes` and press Enter
- Enter the **root password** from your Scala welcome email
  - **The screen will stay completely blank as you type or paste** — no dots, no stars, nothing. This is normal! Just paste your password and press Enter. It's there, you just can't see it.

Once you're in, you'll see a command prompt on your server.

**Change your root password immediately** (the one from the email was sent in plaintext):

```bash
passwd
```

**If you picked "Rocky Linux 10" (without SPanel) in Step 1**, you're good — skip straight to Step 3.

**If you picked "Rocky Linux 10 with SPanel"**, disable SPanel's web server so our installer can use the ports it needs:

```bash
systemctl mask --now httpd
systemctl mask --now nginx
```

> This disables SPanel's web admin UI, but you won't need it — everything is managed via SSH after the installer runs.

### Step 3: Run the installer

```bash
curl -fsSL https://raw.githubusercontent.com/loponai/oneshotteamspeak/main/install.sh | sudo bash
```

You'll be asked for:
1. **Database** — SQLite (simple, default) or MariaDB (production, scalable)
2. **Server admin password** — for the ServerQuery admin interface (optional — auto-generated if skipped)

The installer handles Docker, firewall, Docker Compose, and all configuration automatically.

### Step 4: Save your credentials

After the installer finishes, it will display:

- **Server Query Admin Account** — username and password for the admin query interface
- **Privilege Key** — a one-time token to claim Server Admin in the TeamSpeak client

> **Write these down immediately.** The privilege key is only shown once. If you lose it, check the credentials file (see [View credentials](#view-credentials) below).

### Step 5: Connect

1. Download the [TeamSpeak 6 Client](https://teamspeak.com/en/downloads/)
2. Open the client and click **Connections** → **Connect**
3. Enter your server IP (e.g. `142.248.180.64`) — the default port is 9987, no need to specify it
4. Click **Connect**
5. When prompted, enter the **Privilege Key** from Step 4 to claim Server Admin permissions

You're in. Start inviting people by sharing your server IP.

---

## What You Get

- **TeamSpeak 6 Server** — latest beta with 32-slot license (auto-renews every 2 months)
- **Docker + Docker Compose** — containerized deployment with auto-restart
- **SQLite or MariaDB** — your choice of database backend
- **Firewall** — UFW (Ubuntu/Debian) or firewalld (Rocky/RHEL), only SSH and TeamSpeak ports open
- **Persistent data** — all server data survives container restarts and updates
- **Credentials file** — server admin password and privilege key saved to disk
- **Install log** — everything logged for troubleshooting

### Ports

| Port | Protocol | Purpose |
|------|----------|---------|
| 9987 | UDP | Voice communication |
| 30033 | TCP | File transfer |
| 10080 | TCP | Web Query (optional, disabled by default) |

## Why Scala Hosting?

| Feature | Why it matters |
|---------|---------------|
| **Full root access** | Required for Docker, firewall, and server configuration |
| **KVM virtualization** | Docker runs natively — no issues like OpenVZ |
| **Unmetered bandwidth** | No surprise bills from voice traffic |
| **NVMe storage** | Fast database I/O |
| **Free snapshots** | Backup before changes, roll back if needed |
| **Scalable** | Add RAM ($3/GB) or CPU ($10/core) anytime |

**Recommended plan:** [Self-Managed Build #1](https://scala.tomspark.tech/) — 2 cores, 4GB RAM, 50GB NVMe at **$19.95/mo**. TeamSpeak 6 is lightweight — even Build #1 is overkill for voice chat.

---

## After Installation

### Using the TeamSpeak Client

After connecting to your server, you'll land in the default channel.

#### Create Channels

1. Right-click on the server name in the channel tree
2. Select **Create Channel**
3. Name it, set a topic, configure permissions (password, max clients, etc.)
4. Click **OK** — the channel appears in the tree

#### Create Sub-Channels

1. Right-click an existing channel
2. Select **Create Sub-Channel**
3. Organize channels into hierarchies (e.g. Gaming > Valorant, Gaming > CS2)

#### Set Up Channel Groups & Permissions

1. Go to **Permissions** → **Channel Groups** to create roles (Moderator, VIP, etc.)
2. Go to **Permissions** → **Server Groups** for server-wide roles
3. Right-click a user → **Set Server Group** to assign roles

#### Invite People

Share your server IP address. Players connect with:
- **IP:** `YOUR_SERVER_IP`
- **Port:** `9987` (default, usually auto-detected)

For a friendlier address, see [DNS & Domain Setup](#dns--domain-setup) below.

### View credentials

```bash
cat /opt/teamspeak/credentials.txt
```

### DNS & Domain Setup

Instead of giving people a raw IP address, set up a domain name for easier connections.

1. Go to your DNS provider (e.g. [Cloudflare](https://www.cloudflare.com/), free)
2. Create an **A record**:

| Type | Name | Content | Proxy status |
|------|------|---------|-------------|
| A | `ts` (or `@`) | Your VPS IP | **DNS only** (grey cloud) |

> **The proxy must be off (grey cloud, "DNS only").** Cloudflare's proxy does not work with UDP voice traffic.

3. Optionally create an **SRV record** so players can connect without specifying the port:

| Type | Service | Protocol | Name | Priority | Weight | Port | Target |
|------|---------|----------|------|----------|--------|------|--------|
| SRV | `_ts3` | `_udp` | `yourdomain.com` | 0 | 5 | 9987 | `ts.yourdomain.com` |

> In Cloudflare: Service = `_ts3`, Protocol = `_udp`, Name = `@` (or your subdomain), Target = `ts.yourdomain.com`, Port = `9987`.

4. Wait for propagation (usually 5–15 minutes)

Players can then connect with `ts.yourdomain.com` instead of an IP address.

### SSH Security Hardening

Your VPS is publicly accessible. After installation, harden SSH access to prevent brute-force attacks.

#### Create a non-root user

```bash
adduser gameadmin
passwd gameadmin          # Set a strong password (required on Rocky/RHEL)
usermod -aG sudo gameadmin   # Ubuntu/Debian
# On Rocky/RHEL, use: usermod -aG wheel gameadmin
```

#### Set up SSH key authentication

On your **local machine** (not the VPS):

```bash
# Generate a key pair (if you don't already have one)
ssh-keygen -t ed25519 -C "your_email@example.com"

# Copy your public key to the VPS
# If your provider uses a non-standard SSH port (Scala uses 6543), add -p 6543
ssh-copy-id -p 6543 gameadmin@YOUR_VPS_IP
```

Test that key-based login works **in a separate terminal window** (keep your current session open as a fallback):

```bash
ssh -p 6543 gameadmin@YOUR_VPS_IP
```

> If your SSH is on the default port 22, omit the `-p 6543` flag.

#### Disable password authentication

> **WARNING: Confirm key-based login works in a SEPARATE terminal before proceeding.** If key auth is not working and you disable passwords, you will be **permanently locked out** of your server. Keep your current SSH session open as a fallback until you verify key-based login in a new window.

Once key-based login is confirmed working, disable password auth on the VPS:

```bash
sudo nano /etc/ssh/sshd_config
```

Find and set these values:

```
PasswordAuthentication no
PermitRootLogin prohibit-password
```

Restart SSH:

```bash
sudo systemctl restart sshd
```

#### Install fail2ban

fail2ban automatically blocks IPs after repeated failed login attempts:

**Rocky/RHEL:**
```bash
sudo dnf install -y epel-release
sudo dnf install -y fail2ban
sudo systemctl enable fail2ban
sudo systemctl start fail2ban
```

**Ubuntu/Debian:**
```bash
sudo apt install -y fail2ban
sudo systemctl enable fail2ban
sudo systemctl start fail2ban
```

> **Important:** After these steps, always use `ssh -p 6543 gameadmin@YOUR_VPS_IP` to connect (omit `-p 6543` if using default port 22), then `sudo` for root commands.

### Automatic Security Updates

Your VPS is exposed to the internet. Configure automatic security patches so you're protected even if you forget to update manually.

**Rocky/RHEL:**
```bash
sudo dnf install -y dnf-automatic
sudo systemctl enable --now dnf-automatic-install.timer
```

**Ubuntu/Debian:**
```bash
sudo apt install -y unattended-upgrades
sudo dpkg-reconfigure -plow unattended-upgrades
```

> You should still manually run full updates (`dnf update` / `apt upgrade`) periodically, but automatic security updates cover critical patches between manual updates.

### Basic Monitoring

Monitor your server for unusual activity:

```bash
last -20                          # Recent logins
who                               # Currently logged-in users
ss -tulnp                         # Open ports and listening services
docker compose -f /opt/teamspeak/docker-compose.yml logs --tail 50  # Recent server logs
```

> If you notice unexpected processes, unfamiliar logins, or high CPU usage (potential crypto mining), investigate immediately.

### DDoS Awareness

Voice servers are frequent DDoS targets. TeamSpeak uses UDP (port 9987), which is directly exposed — Cloudflare's proxy cannot protect UDP traffic (it must be set to "DNS only").

Mitigations:
- Choose a VPS provider with built-in DDoS protection
- Consider DDoS mitigation services if you experience attacks
- Monitor traffic with `iftop` or `vnstat` to spot anomalies early

### Privacy & GDPR

Running a voice server collects user data including usernames, IP addresses, and connection logs. If you or your users are in the EU, you may have GDPR obligations. Consider publishing a privacy policy for your server that explains what data you collect and how long you retain it.

---

## Managing Your Server

### Everyday Commands

```bash
cd /opt/teamspeak

docker compose ps                # See what's running
docker compose logs -f           # View live logs (Ctrl+C to exit)
docker compose logs --tail 50    # View last 50 log lines
docker compose restart           # Restart the server
docker compose down              # Stop everything
docker compose up -d             # Start everything
```

### Update to Latest Version

```bash
cd /opt/teamspeak
docker compose pull
docker compose up -d
```

> The 32-slot beta license auto-renews every two months. No action needed.

### Server Configuration

You can customize the server by adding environment variables to the Docker Compose file.

```bash
nano /opt/teamspeak/docker-compose.yml
```

Common settings to add under `environment:`:

| Variable | Default | What it does |
|----------|---------|-------------|
| `TSSERVER_DEFAULT_PORT` | `9987` | Voice port (UDP) |
| `TSSERVER_FILE_TRANSFER_PORT` | `30033` | File transfer port (TCP) |
| `TSSERVER_QUERY_HTTP_ENABLED` | `0` | Enable HTTP query interface (`1` to enable) |
| `TSSERVER_QUERY_HTTP_PORT` | `10080` | HTTP query port |
| `TSSERVER_LOG_PATH` | `logs` | Log directory (relative to `/var/tsserver/`) |
| `TSSERVER_VOICE_IP` | `0.0.0.0,::` | Voice bind address (IPv4 and IPv6) |
| `TSSERVER_QUERY_ADMIN_PASSWORD` | (auto) | Override the ServerQuery admin password |

After editing, restart:

```bash
cd /opt/teamspeak && docker compose down && docker compose up -d
```

For the full list of configuration options, see [CONFIG.md](https://github.com/teamspeak/teamspeak6-server/blob/main/CONFIG.md).

### YAML Configuration File (Advanced)

For complex setups, you can use a `tsserver.yaml` config file instead of environment variables:

1. Generate a config template:
   ```bash
   docker compose exec teamspeak ./tsserver --write-config-file
   ```
2. Edit the generated file in the data volume
3. Set the config file path:
   ```yaml
   environment:
     - TSSERVER_CONFIG_FILE=/var/tsserver/tsserver.yaml
   ```
4. Restart the server

### Switching to MariaDB (After Initial SQLite Setup)

If you started with SQLite and want to migrate to MariaDB later:

> **Note:** There is no built-in migration tool. You would need to start fresh with a new database. Back up your SQLite data first.

### Backup Your Data

All persistent data lives in the Docker volume. To back up:

```bash
cd /opt/teamspeak
docker compose down
docker run --rm -v teamspeak-data:/data -v $(pwd):/backup alpine \
  tar -czf /backup/teamspeak-backup-$(date +%Y%m%d).tar.gz -C /data .
docker compose up -d
```

To restore:

```bash
cd /opt/teamspeak
docker compose down
docker run --rm -v teamspeak-data:/data -v $(pwd):/backup alpine \
  sh -c "rm -rf /data/* && tar -xzf /backup/teamspeak-backup-TIMESTAMP.tar.gz -C /data"
docker compose up -d
```

Replace `TIMESTAMP` with the date from your backup file (e.g. `20260214`).

---

## ServerQuery Interface

TeamSpeak provides a powerful remote administration interface called ServerQuery. This lets you manage the server programmatically or via command line — useful for bots, monitoring, and automation.

### Access via Web Query (HTTP)

1. Enable it in your `docker-compose.yml`:
   ```yaml
   environment:
     - TSSERVER_QUERY_HTTP_ENABLED=1
     - TSSERVER_QUERY_HTTP_PORT=10080
   ports:
     - "10080:10080/tcp"
   ```
2. Restart the server
3. Access at `http://YOUR_SERVER_IP:10080`
4. Log in with the ServerQuery admin credentials from `credentials.txt`

### Common Query Commands

| Command | What it does |
|---------|-------------|
| `serverinfo` | Show server info (name, slots, uptime) |
| `clientlist` | List connected clients |
| `channellist` | List all channels |
| `serveredit virtualserver_name=NewName` | Rename the server |
| `serveredit virtualserver_maxclients=32` | Set max clients |
| `serveredit virtualserver_welcomemessage=Hello!` | Set welcome message |
| `banclient clid=5 time=3600 banreason=Spamming` | Ban a client (time in seconds, 0 = permanent) |
| `clientkick clid=5 reasonid=5 reasonmsg=Bye` | Kick a client (multi-word reasons use `\s` for spaces) |

---

## Troubleshooting

### Server won't start

```bash
cd /opt/teamspeak
docker compose logs --tail 100    # Check for errors
docker compose ps                 # Check container status
docker --version                  # Verify Docker is installed
```

### Players can't connect

1. **Verify the server is running:** `docker compose ps` — should show "Up"
2. **Check the firewall:** `ufw status` (Ubuntu/Debian) or `firewall-cmd --list-ports` (Rocky/RHEL) — port 9987/udp must be open
3. **Confirm it's UDP, not TCP** — voice uses UDP on port 9987
4. **Test locally:** `docker compose logs` — look for "listening on 0.0.0.0:9987"
5. **Port not exposed?** Verify the `docker-compose.yml` has `"9987:9987/udp"` in the ports section

### File transfers failing

1. Check port 30033/tcp is open in your firewall
2. Verify `"30033:30033/tcp"` is in the Docker Compose ports
3. Check logs: `docker compose logs | grep -i transfer`

### Lost the privilege key

```bash
cat /opt/teamspeak/credentials.txt
```

If the credentials file doesn't have it, check the initial Docker logs:

```bash
docker compose logs | grep -i "privilege key"
```

If it's truly lost, you can generate a new one by adding the `TSSERVER_QUERY_ADMIN_PASSWORD` environment variable to your `docker-compose.yml` and restarting:

```bash
cd /opt/teamspeak
nano docker-compose.yml
# Add under environment: TSSERVER_QUERY_ADMIN_PASSWORD=yournewpassword
docker compose down && docker compose up -d
```

Then connect via ServerQuery (web query or SSH query) and use `tokenadd` to generate a new privilege key.

### "License accepted" error

Make sure `TSSERVER_LICENSE_ACCEPTED=accept` is set in your `docker-compose.yml` environment section.

### High CPU or memory usage

TeamSpeak 6 is lightweight. If you see high resource usage:
- Check for runaway processes: `docker stats`
- Restart the container: `docker compose restart`
- Check logs for errors: `docker compose logs --tail 200`

---

## Uninstalling

```bash
sudo /opt/teamspeak/uninstall.sh
```

> **Prefer to review first?** `cat /opt/teamspeak/uninstall.sh` then run it.

Permanently destroys all data including server configuration, channels, permissions, and user data.

---

## Reference

### Requirements

- **Ubuntu 22.04+**, **Debian 12+**, or **Rocky Linux 8+** on an unmanaged VPS with full root access
- 1 GB RAM minimum (TeamSpeak 6 is very lightweight)
- Ports 9987/udp and 30033/tcp available

### Beta Limitations

| Limitation | Details |
|------------|---------|
| **32-slot cap** | Beta license limited to 32 concurrent users |
| **No TS3 migration** | TS3 licenses and data are not compatible with TS6 |
| **No license upgrades** | Cannot purchase larger licenses during beta |
| **Auto-renewal** | Beta license renews automatically every 2 months |

### Architecture

```
Internet → Docker Host
              └→ teamspeak-server (9987/udp, 30033/tcp)
                   ├→ Voice Engine
                   ├→ File Transfer
                   ├→ ServerQuery (optional: 10080/tcp)
                   └→ SQLite or MariaDB
```

**With MariaDB:**
```
Internet → Docker Host
              ├→ teamspeak-server (9987/udp, 30033/tcp)
              │    ├→ Voice Engine
              │    ├→ File Transfer
              │    └→ ServerQuery (optional: 10080/tcp)
              └→ mariadb (internal only)
                   └→ teamspeak6 database
```

### Key Files

| File | What it does |
|------|-------------|
| `/opt/teamspeak/docker-compose.yml` | Container definitions and configuration |
| `/opt/teamspeak/credentials.txt` | ServerQuery admin password and privilege key |
| `/opt/teamspeak/.env` | Generated secrets (MariaDB passwords if applicable) |
| Docker volume: `teamspeak-data` | Server database, logs, license, and file transfers |
| Docker volume: `mariadb-data` | MariaDB database (if using MariaDB) |

### Quick Reference

| What | Value |
|------|-------|
| **Install directory** | `/opt/teamspeak` |
| **Service** | Docker Compose |
| **Default voice port** | `9987/udp` |
| **File transfer port** | `30033/tcp` |
| **Web query port** | `10080/tcp` (optional) |
| **Start** | `cd /opt/teamspeak && docker compose up -d` |
| **Stop** | `cd /opt/teamspeak && docker compose down` |
| **Logs** | `cd /opt/teamspeak && docker compose logs -f` |
| **Update** | `cd /opt/teamspeak && docker compose pull && docker compose up -d` |

### Sources

- [TeamSpeak 6 Server GitHub](https://github.com/teamspeak/teamspeak6-server)
- [TeamSpeak 6 Server Docker Image](https://hub.docker.com/r/teamspeaksystems/teamspeak6-server)
- [TeamSpeak 6 Server CONFIG.md](https://github.com/teamspeak/teamspeak6-server/blob/main/CONFIG.md)
- [TeamSpeak Self-Hosting Guide](https://support.teamspeak.com/hc/en-us/articles/28866578414877-HOW-TO-SELF-HOST-THE-TEAMSPEAK-6-BETA-SERVER)
- [Scala Hosting Self-Managed Linux VPS](https://scala.tomspark.tech/)
