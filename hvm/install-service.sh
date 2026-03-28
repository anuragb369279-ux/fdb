#!/bin/bash
# PVM Panel - Service Installer
# Installs pvm-panel and pvm-node as systemd services
# Usage: sudo bash install-service.sh [--panel-only | --node-only]

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

info()    { echo -e "${CYAN}[INFO]${NC}  $*"; }
success() { echo -e "${GREEN}[OK]${NC}    $*"; }
warn()    { echo -e "${YELLOW}[WARN]${NC}  $*"; }
error()   { echo -e "${RED}[ERROR]${NC} $*"; exit 1; }

# Must be root
[ "$EUID" -ne 0 ] && error "Please run as root: sudo bash install-service.sh"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALL_DIR="/opt/pvm"
SYSTEMD_DIR="/etc/systemd/system"
PYTHON=$(which python3 || which python || echo "python3")

INSTALL_PANEL=true
INSTALL_NODE=true

case "$1" in
    --panel-only) INSTALL_NODE=false ;;
    --node-only)  INSTALL_PANEL=false ;;
esac

echo ""
echo "========================================"
echo "   PVM Panel - Service Installer"
echo "========================================"
echo ""

# ── Step 1: Copy files to /opt/pvm ──────────────────────────────────────────
info "Installing PVM files to $INSTALL_DIR..."
mkdir -p "$INSTALL_DIR"

if [ "$SCRIPT_DIR" != "$INSTALL_DIR" ]; then
    cp -r "$SCRIPT_DIR"/. "$INSTALL_DIR/"
    success "Files copied to $INSTALL_DIR"
else
    success "Already in $INSTALL_DIR"
fi

# ── Step 2: Install Python dependencies ─────────────────────────────────────
if [ -f "$INSTALL_DIR/requirements.txt" ]; then
    info "Installing Python dependencies..."
    "$PYTHON" -m pip install -q -r "$INSTALL_DIR/requirements.txt" && success "Dependencies installed" || warn "Some dependencies may have failed"
fi

# ── Step 3: Update service files with correct paths ─────────────────────────
sed -i "s|/opt/pvm|$INSTALL_DIR|g" "$INSTALL_DIR/pvm-panel.service"
sed -i "s|/opt/pvm|$INSTALL_DIR|g" "$INSTALL_DIR/pvm-node.service"
sed -i "s|/usr/bin/python3|$PYTHON|g" "$INSTALL_DIR/pvm-panel.service"
sed -i "s|/usr/bin/python3|$PYTHON|g" "$INSTALL_DIR/pvm-node.service"

# ── Step 4: Install panel service ───────────────────────────────────────────
if $INSTALL_PANEL; then
    info "Installing pvm-panel systemd service..."
    cp "$INSTALL_DIR/pvm-panel.service" "$SYSTEMD_DIR/pvm-panel.service"
    systemctl daemon-reload
    systemctl enable pvm-panel
    success "pvm-panel service installed and enabled"
fi

# ── Step 5: Install node service ────────────────────────────────────────────
if $INSTALL_NODE; then
    info "Installing pvm-node systemd service..."
    cp "$INSTALL_DIR/pvm-node.service" "$SYSTEMD_DIR/pvm-node.service"
    systemctl daemon-reload
    systemctl enable pvm-node
    success "pvm-node service installed and enabled"
fi

# ── Step 6: Make shell scripts executable ───────────────────────────────────
chmod +x "$INSTALL_DIR"/*.sh 2>/dev/null || true

# ── Step 7: Start services ───────────────────────────────────────────────────
echo ""
info "Starting services..."

if $INSTALL_PANEL; then
    systemctl restart pvm-panel
    sleep 2
    if systemctl is-active --quiet pvm-panel; then
        success "pvm-panel is running"
    else
        warn "pvm-panel failed to start. Check: journalctl -u pvm-panel -n 30"
    fi
fi

if $INSTALL_NODE; then
    systemctl restart pvm-node
    sleep 2
    if systemctl is-active --quiet pvm-node; then
        success "pvm-node is running"
    else
        warn "pvm-node failed to start. Check: journalctl -u pvm-node -n 30"
    fi
fi

# ── Done ─────────────────────────────────────────────────────────────────────
echo ""
echo "========================================"
echo -e "${GREEN}  Installation complete!${NC}"
echo "========================================"
echo ""
echo "  Useful commands:"
echo ""
if $INSTALL_PANEL; then
echo -e "  ${CYAN}Panel:${NC}"
echo "    systemctl start   pvm-panel"
echo "    systemctl stop    pvm-panel"
echo "    systemctl restart pvm-panel"
echo "    systemctl status  pvm-panel"
echo "    journalctl -u pvm-panel -f        # live logs"
echo ""
fi
if $INSTALL_NODE; then
echo -e "  ${CYAN}Node Agent:${NC}"
echo "    systemctl start   pvm-node"
echo "    systemctl stop    pvm-node"
echo "    systemctl restart pvm-node"
echo "    systemctl status  pvm-node"
echo "    journalctl -u pvm-node -f         # live logs"
echo ""
fi
echo "  Config: $INSTALL_DIR/.env"
echo ""
