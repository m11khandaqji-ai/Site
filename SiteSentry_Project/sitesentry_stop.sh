#!/bin/bash

#############################################################################
# 🛑 SITESENTRY ROBOT - SYSTEM STOP SCRIPT
# 
# Purpose: Cleanly stop all robot components
# Usage: bash sitesentry_stop.sh
#############################################################################

PROJECT_DIR="/home/fablab5/Desktop/SiteSentry_Project"
LOG_DIR="$PROJECT_DIR/logs"
LOG_FILE="$LOG_DIR/sitesentry_stop_$(date +%Y%m%d_%H%M%S).log"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# ==================== FUNCTIONS ====================

log_msg() {
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo -e "[${timestamp}] $1" | tee -a "$LOG_FILE"
}

log_info() {
    log_msg "${BLUE}[INFO]${NC} $1"
}

log_success() {
    log_msg "${GREEN}[✓]${NC} $1"
}

log_error() {
    log_msg "${RED}[✗]${NC} $1"
}

log_warning() {
    log_msg "${YELLOW}[!]${NC} $1"
}

log_section() {
    log_msg "${CYAN}════════════════════════════════════════════════════${NC}"
    log_msg "${CYAN}$1${NC}"
    log_msg "${CYAN}════════════════════════════════════════════════════${NC}"
}

kill_process() {
    local process_name=$1
    local process_pattern=$2
    
    local pids=$(pgrep -f "$process_pattern")
    
    if [ -z "$pids" ]; then
        log_warning "$process_name not running"
        return 0
    fi
    
    log_info "Stopping $process_name (PIDs: $pids)..."
    
    # Try graceful shutdown first
    kill $pids 2>/dev/null
    sleep 2
    
    # Force kill if still running
    if pgrep -f "$process_pattern" > /dev/null 2>&1; then
        log_warning "Force killing $process_name..."
        kill -9 $pids 2>/dev/null
        sleep 1
    fi
    
    if pgrep -f "$process_pattern" > /dev/null 2>&1; then
        log_error "Failed to stop $process_name"
        return 1
    else
        log_success "$process_name stopped"
        return 0
    fi
}

# ==================== MAIN EXECUTION ====================

main() {
    mkdir -p "$LOG_DIR"
    
    clear
    echo -e "${CYAN}"
    echo "╔════════════════════════════════════════════════════╗"
    echo "║     🛑 SITESENTRY ROBOT SYSTEM - SHUTDOWN 🛑      ║"
    echo "╚════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    log_section "Stopping All Components"
    
    # Stop in reverse order of startup
    kill_process "Web Dashboard" "http.server"
    kill_process "Telegram Bot" "telegram_bot"
    kill_process "Dashboard Node" "dashboard_node"
    kill_process "Vision Node" "vision_node"
    kill_process "Micro-ROS Agent" "micro_ros_agent"
    
    log_section "Shutdown Complete"
    
    log_msg ""
    log_msg "╔════════════════════════════════════════════════════╗"
    echo -e "${GREEN}║        ✓ ALL COMPONENTS STOPPED ✓              ║${NC}"
    log_msg "╚════════════════════════════════════════════════════╝"
    log_msg ""
    
    log_msg "📁 Stop Log saved to: $LOG_FILE"
    log_msg ""
    log_msg "🔄 TO START AGAIN:"
    log_msg "  bash $PROJECT_DIR/sitesentry_startup_boot.sh"
    log_msg ""
}

# ==================== SCRIPT ENTRY ====================

if [ "${BASH_SOURCE[0]}" == "${0}" ]; then
    main "$@"
fi
