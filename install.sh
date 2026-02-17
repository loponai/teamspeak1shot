#!/usr/bin/env bash
#
# TeamSpeak 6 — One-Shot Installer
# https://github.com/loponai/teamspeak1shot
#
set -euo pipefail

# ─── Colors ──────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
BOLD='\033[1m'
NC='\033[0m'

# ─── Config ──────────────────────────────────────────────
INSTALL_DIR="/opt/teamspeak"
LOG_FILE="/var/log/teamspeak-install.log"

# ─── Helpers ─────────────────────────────────────────────
log()  { echo -e "$@"; }
fail() { echo -e "${RED}Error: $*${NC}" >&2; exit 1; }

generate_password() {
    tr -dc 'A-Za-z0-9' </dev/urandom | head -c 24
}

# ─── Pre-flight checks ──────────────────────────────────
[[ $EUID -eq 0 ]] || fail "This script must be run as root (or with sudo)."

if [[ -f "$INSTALL_DIR/docker-compose.yml" ]]; then
    fail "TeamSpeak 6 is already installed at $INSTALL_DIR\nTo reinstall: sudo $INSTALL_DIR/uninstall.sh"
fi

# ─── Init log ───────────────────────────────────────────
mkdir -p "$(dirname "$LOG_FILE")"
echo "=== TeamSpeak 6 install started $(date) ===" >> "$LOG_FILE"

# ─── Banner ─────────────────────────────────────────────
log ""
log "${GREEN}${BOLD}========================================"
log "  TeamSpeak 6 — One-Shot Installer"
log "========================================${NC}"
log ""

# ─── Detect OS ──────────────────────────────────────────
if [[ -f /etc/os-release ]]; then
    . /etc/os-release
    OS="${ID:-unknown}"
    OS_VERSION="${VERSION_ID:-0}"
else
    fail "Cannot detect OS (/etc/os-release not found)."
fi
log "  OS: ${BLUE}${PRETTY_NAME:-$OS $OS_VERSION}${NC}"

# ─── Interactive prompts ────────────────────────────────
# Read from /dev/tty so this works with curl|bash
log ""
log "${BOLD}Choose your database:${NC}"
log "  1) SQLite  — simple, zero config (recommended)"
log "  2) MariaDB — production-grade, separate container"
log ""

DB_CHOICE=""
if read -rp "  Enter 1 or 2 [1]: " DB_CHOICE < /dev/tty 2>/dev/null; then
    :
fi
DB_CHOICE=${DB_CHOICE:-1}
USE_MARIADB=false
[[ "$DB_CHOICE" == "2" ]] && USE_MARIADB=true

if [[ "$USE_MARIADB" == true ]]; then
    log "  → ${GREEN}MariaDB${NC}"
else
    log "  → ${GREEN}SQLite${NC}"
fi

log ""
ADMIN_PASSWORD=""
if read -rp "  Set ServerQuery admin password (Enter = auto-generate): " ADMIN_PASSWORD < /dev/tty 2>/dev/null; then
    :
fi
if [[ -z "$ADMIN_PASSWORD" ]]; then
    ADMIN_PASSWORD=$(generate_password)
    log "  → ${GREEN}Auto-generated${NC}"
else
    log "  → ${GREEN}Custom password set${NC}"
fi

log ""
log "${BOLD}Installing...${NC}"
log ""

# ─── Install Docker ─────────────────────────────────────
if command -v docker &>/dev/null; then
    log "  [1/5] Docker: ${GREEN}already installed${NC}"
else
    log "  [1/5] Docker: ${YELLOW}installing...${NC}"
    curl -fsSL https://get.docker.com | sh >> "$LOG_FILE" 2>&1
    systemctl enable --now docker >> "$LOG_FILE" 2>&1
    log "  [1/5] Docker: ${GREEN}installed${NC}"
fi

# Verify compose plugin
if ! docker compose version &>/dev/null; then
    log "        Compose: ${YELLOW}installing plugin...${NC}"
    case "$OS" in
        ubuntu|debian)
            apt-get update -y >> "$LOG_FILE" 2>&1
            apt-get install -y docker-compose-plugin >> "$LOG_FILE" 2>&1
            ;;
        rocky|rhel|almalinux|centos|fedora)
            dnf install -y docker-compose-plugin >> "$LOG_FILE" 2>&1 || yum install -y docker-compose-plugin >> "$LOG_FILE" 2>&1
            ;;
        *) fail "Could not install Docker Compose plugin. Install it manually and re-run." ;;
    esac
fi
log "        Compose: ${GREEN}ready${NC}"

# ─── Firewall ───────────────────────────────────────────
SSH_PORTS=$(ss -tlnp 2>/dev/null | grep -i ssh | awk '{print $4}' | grep -oP '\d+$' | sort -u || echo "22")

case "$OS" in
    ubuntu|debian)
        if ! command -v ufw &>/dev/null; then
            apt-get install -y ufw >> "$LOG_FILE" 2>&1
        fi
        for port in $SSH_PORTS; do
            ufw allow "$port/tcp" >> "$LOG_FILE" 2>&1 || true
        done
        ufw allow 9987/udp >> "$LOG_FILE" 2>&1
        ufw allow 30033/tcp >> "$LOG_FILE" 2>&1
        yes 2>/dev/null | ufw enable >> "$LOG_FILE" 2>&1 || true
        log "  [2/5] Firewall: ${GREEN}UFW configured${NC}"
        ;;
    rocky|rhel|almalinux|centos|fedora)
        if ! systemctl is-active --quiet firewalld 2>/dev/null; then
            dnf install -y firewalld >> "$LOG_FILE" 2>&1 || yum install -y firewalld >> "$LOG_FILE" 2>&1 || true
            systemctl enable --now firewalld >> "$LOG_FILE" 2>&1 || true
        fi
        if systemctl is-active --quiet firewalld 2>/dev/null; then
            for port in $SSH_PORTS; do
                firewall-cmd --permanent --add-port="$port/tcp" >> "$LOG_FILE" 2>&1 || true
            done
            firewall-cmd --permanent --add-port=9987/udp >> "$LOG_FILE" 2>&1
            firewall-cmd --permanent --add-port=30033/tcp >> "$LOG_FILE" 2>&1
            firewall-cmd --reload >> "$LOG_FILE" 2>&1
            log "  [2/5] Firewall: ${GREEN}firewalld configured${NC}"
        else
            log "  [2/5] Firewall: ${YELLOW}skipped — open 9987/udp and 30033/tcp manually${NC}"
        fi
        ;;
    *)
        log "  [2/5] Firewall: ${YELLOW}skipped — open 9987/udp and 30033/tcp manually${NC}"
        ;;
esac

# ─── Create install directory ───────────────────────────
mkdir -p "$INSTALL_DIR"

# ─── Write .env (passwords never stored in compose file) ─
if [[ "$USE_MARIADB" == true ]]; then
    cat > "$INSTALL_DIR/.env" <<EOF
ADMIN_PASSWORD=$ADMIN_PASSWORD
MARIADB_ROOT_PASSWORD=$(generate_password)
MARIADB_PASSWORD=$(generate_password)
EOF
else
    cat > "$INSTALL_DIR/.env" <<EOF
ADMIN_PASSWORD=$ADMIN_PASSWORD
EOF
fi
chmod 600 "$INSTALL_DIR/.env"

# ─── Write docker-compose.yml ───────────────────────────
if [[ "$USE_MARIADB" == true ]]; then
    cat > "$INSTALL_DIR/docker-compose.yml" <<'COMPOSE'
services:
  teamspeak:
    image: teamspeaksystems/teamspeak6-server:latest
    container_name: teamspeak-server
    restart: unless-stopped
    ports:
      - "9987:9987/udp"
      - "30033:30033/tcp"
    environment:
      - TSSERVER_LICENSE_ACCEPTED=accept
      - TSSERVER_DATABASE_PLUGIN=mariadb
      - TSSERVER_DATABASE_HOST=mariadb
      - TSSERVER_DATABASE_PORT=3306
      - TSSERVER_DATABASE_USERNAME=teamspeak
      - TSSERVER_DATABASE_PASSWORD=${MARIADB_PASSWORD}
      - TSSERVER_DATABASE_NAME=teamspeak6
      - TSSERVER_QUERY_ADMIN_PASSWORD=${ADMIN_PASSWORD}
    volumes:
      - teamspeak-data:/var/tsserver
    depends_on:
      mariadb:
        condition: service_healthy

  mariadb:
    image: mariadb:11
    container_name: teamspeak-mariadb
    restart: unless-stopped
    environment:
      - MYSQL_ROOT_PASSWORD=${MARIADB_ROOT_PASSWORD}
      - MYSQL_DATABASE=teamspeak6
      - MYSQL_USER=teamspeak
      - MYSQL_PASSWORD=${MARIADB_PASSWORD}
    volumes:
      - mariadb-data:/var/lib/mysql
    healthcheck:
      test: ["CMD", "healthcheck.sh", "--connect", "--innodb_initialized"]
      interval: 10s
      timeout: 5s
      retries: 5

volumes:
  teamspeak-data:
  mariadb-data:
COMPOSE
else
    cat > "$INSTALL_DIR/docker-compose.yml" <<'COMPOSE'
services:
  teamspeak:
    image: teamspeaksystems/teamspeak6-server:latest
    container_name: teamspeak-server
    restart: unless-stopped
    ports:
      - "9987:9987/udp"
      - "30033:30033/tcp"
    environment:
      - TSSERVER_LICENSE_ACCEPTED=accept
      - TSSERVER_QUERY_ADMIN_PASSWORD=${ADMIN_PASSWORD}
    volumes:
      - teamspeak-data:/var/tsserver

volumes:
  teamspeak-data:
COMPOSE
fi

log "  [3/5] Config: ${GREEN}created${NC}"

# ─── Pull and start ─────────────────────────────────────
log "  [4/5] Pulling TeamSpeak 6 image..."
cd "$INSTALL_DIR"
docker compose pull >> "$LOG_FILE" 2>&1
log "  [4/5] Image: ${GREEN}pulled${NC}"

log "  [5/5] Starting server..."
docker compose up -d >> "$LOG_FILE" 2>&1

# Wait for privilege key (up to 60s)
log "        Waiting for first-run initialization..."
PRIV_KEY=""
for _ in $(seq 1 30); do
    sleep 2
    PRIV_KEY=$(docker compose logs teamspeak 2>&1 | grep -oP 'token=\K\S+' | head -1 || true)
    [[ -n "$PRIV_KEY" ]] && break
done
log "  [5/5] Server: ${GREEN}running${NC}"

# ─── Save credentials ──────────────────────────────────
cat > "$INSTALL_DIR/credentials.txt" <<EOF
========================================
  TeamSpeak 6 Server Credentials
  Generated: $(date)
========================================

ServerQuery Admin:
  Username: serveradmin
  Password: $ADMIN_PASSWORD

Privilege Key:
  ${PRIV_KEY:-(not captured — see below)}

========================================
If the privilege key is missing, run:
  docker compose -f $INSTALL_DIR/docker-compose.yml logs | grep token=
========================================
EOF
chmod 600 "$INSTALL_DIR/credentials.txt"

# ─── Create uninstall script ───────────────────────────
cat > "$INSTALL_DIR/uninstall.sh" <<'UNINSTALL'
#!/usr/bin/env bash
set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m'

[[ $EUID -eq 0 ]] || { echo -e "${RED}Run as root.${NC}"; exit 1; }

echo -e "${RED}WARNING: This will permanently destroy ALL TeamSpeak server data.${NC}"
echo "Including: configuration, channels, permissions, and user data."
echo ""
read -rp "Type 'yes' to confirm: " CONFIRM
[[ "$CONFIRM" == "yes" ]] || { echo "Cancelled."; exit 0; }

cd /opt/teamspeak
docker compose down -v 2>/dev/null || true
rm -rf /opt/teamspeak
echo -e "${GREEN}TeamSpeak 6 uninstalled. Docker was left in place.${NC}"
UNINSTALL
chmod +x "$INSTALL_DIR/uninstall.sh"

# ─── Print results ──────────────────────────────────────
SERVER_IP=$(hostname -I 2>/dev/null | awk '{print $1}' || echo "YOUR_SERVER_IP")

log ""
log "${GREEN}${BOLD}========================================"
log "  Installation Complete!"
log "========================================${NC}"
log ""
log "  ${BOLD}ServerQuery Admin${NC}"
log "    Username:  serveradmin"
log "    Password:  $ADMIN_PASSWORD"
log ""
if [[ -n "$PRIV_KEY" ]]; then
    log "  ${BOLD}Privilege Key${NC}"
    log "    $PRIV_KEY"
else
    log "  ${YELLOW}Privilege Key${NC}"
    log "    Still initializing. Run:"
    log "    docker compose -f $INSTALL_DIR/docker-compose.yml logs | grep token="
fi
log ""
log "  ${BOLD}Connect with TeamSpeak 6${NC}"
log "    Server address: ${BLUE}$SERVER_IP${NC}"
log ""
log "  Credentials saved: ${BLUE}$INSTALL_DIR/credentials.txt${NC}"
log "  Uninstall:         ${BLUE}sudo $INSTALL_DIR/uninstall.sh${NC}"
log ""

echo "=== Install finished $(date) ===" >> "$LOG_FILE"
