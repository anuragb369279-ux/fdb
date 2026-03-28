#!/bin/bash
# PVM Panel - Management CLI
# Usage: bash manage.sh <command> [target]
#
# Commands:
#   start   [panel|node|all]   Start service(s)
#   stop    [panel|node|all]   Stop service(s)
#   restart [panel|node|all]   Restart service(s)
#   status  [panel|node|all]   Show status
#   logs    [panel|node]       Tail live logs
#   install                    Install as systemd services
#   update                     Pull latest & restart
#   bg                         Run panel in background (no systemd)
#   bg-stop                    Stop background panel

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CMD="${1:-help}"
TARGET="${2:-all}"

# ── Colors ───────────────────────────────────────────────────────────────────
G='\033[0;32m'; Y='\033[1;33m'; C='\033[0;36m'; R='\033[0;31m'; N='\033[0m'

use_systemd() { command -v systemctl &>/dev/null && systemctl list-units --type=service 2>/dev/null | grep -q "pvm-"; }

svc_action() {
    local action=$1 svc=$2
    if use_systemd && systemctl list-unit-files "${svc}.service" &>/dev/null; then
        systemctl "$action" "$svc"
    else
        echo -e "${Y}[WARN]${N} systemd service '$svc' not installed. Use 'bash manage.sh install' first."
        return 1
    fi
}

do_start()   { svc_action start   "$1"; }
do_stop()    { svc_action stop    "$1"; }
do_restart() { svc_action restart "$1"; }
do_status()  { svc_action status  "$1"; }

run_for_target() {
    local fn=$1
    case "$TARGET" in
        panel) $fn pvm-panel ;;
        node)  $fn pvm-node  ;;
        all)   $fn pvm-panel; $fn pvm-node ;;
        *)     echo -e "${R}Unknown target: $TARGET${N}"; exit 1 ;;
    esac
}

case "$CMD" in
    start)
        echo -e "${C}Starting $TARGET...${N}"
        run_for_target do_start
        ;;

    stop)
        echo -e "${C}Stopping $TARGET...${N}"
        run_for_target do_stop
        ;;

    restart)
        echo -e "${C}Restarting $TARGET...${N}"
        run_for_target do_restart
        ;;

    status)
        run_for_target do_status
        ;;

    logs)
        case "$TARGET" in
            node)  journalctl -u pvm-node  -f --no-pager ;;
            *)     journalctl -u pvm-panel -f --no-pager ;;
        esac
        ;;

    install)
        bash "$SCRIPT_DIR/install-service.sh" "${@:2}"
        ;;

    bg)
        # Background mode without systemd
        bash "$SCRIPT_DIR/start.sh"
        ;;

    bg-stop)
        bash "$SCRIPT_DIR/stop.sh"
        ;;

    bg-status)
        bash "$SCRIPT_DIR/status.sh"
        ;;

    bg-restart)
        bash "$SCRIPT_DIR/restart.sh"
        ;;

    update)
        echo -e "${C}Updating PVM Panel...${N}"
        if [ -d "$SCRIPT_DIR/.git" ]; then
            git -C "$SCRIPT_DIR" pull
        else
            echo -e "${Y}Not a git repo. Update manually.${N}"
        fi
        echo -e "${C}Restarting services...${N}"
        run_for_target do_restart
        ;;

    help|*)
        echo ""
        echo -e "${C}PVM Panel - Management CLI${N}"
        echo "Usage: bash manage.sh <command> [panel|node|all]"
        echo ""
        echo "  Systemd commands (requires install first):"
        echo "    start   [panel|node|all]   Start service(s)"
        echo "    stop    [panel|node|all]   Stop service(s)"
        echo "    restart [panel|node|all]   Restart service(s)"
        echo "    status  [panel|node|all]   Show status"
        echo "    logs    [panel|node]       Tail live logs"
        echo "    install                    Install as systemd services"
        echo ""
        echo "  Background mode (no systemd needed):"
        echo "    bg                         Start panel in background"
        echo "    bg-stop                    Stop background panel"
        echo "    bg-status                  Show background panel status"
        echo "    bg-restart                 Restart background panel"
        echo ""
        echo "  Other:"
        echo "    update                     Pull latest & restart"
        echo ""
        ;;
esac
