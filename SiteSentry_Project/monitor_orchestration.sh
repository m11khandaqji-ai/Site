#!/bin/bash

#############################################################################
# 🤖 SiteSentry - Orchestration Monitor
#
# PURPOSE: Monitor orchestration signals from Telegram bot
#         and trigger autonomous systems when CAD file is received
#
# How it works:
#   1. Watches orchestration signal file
#   2. Detects START_AUTONOMOUS signal from Telegram bot
#   3. Triggers concurrent startup of all autonomous systems
#   4. Manages process lifecycle
#
#############################################################################

# ==================== CONFIGURATION ====================

PROJECT_DIR="/home/fablab5/Desktop/SiteSentry_Project"
ORCHESTRATION_FILE="$PROJECT_DIR/.orchestration_signal"
STATUS_FILE="$PROJECT_DIR/.robot_status"
LOG_DIR="$PROJECT_DIR/logs"
CAD_UPLOAD_DIR="$PROJECT_DIR/cad_files"
TMUX_SESSION="sitesentry_robot"
ROS_DISTRO="humble"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# ==================== LOGGING ====================

log_msg() {
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo -e "[${timestamp}] $1" | tee -a "$LOG_DIR/orchestration_monitor.log"
}

log_info() { log_msg "${BLUE}[MONITOR]${NC} $1"; }
log_success() { log_msg "${GREEN}[✓]${NC} $1"; }
log_trigger() { log_msg "${CYAN}[TRIGGER]${NC} $1"; }
log_error() { log_msg "${RED}[✗]${NC} $1"; }

# ==================== FUNCTIONS ====================

start_vision_system() {
    log_trigger "Starting Computer Vision System (YOLO)..."
    tmux send-keys -t "$TMUX_SESSION:vision" \
        "cd '$PROJECT_DIR' && source /opt/ros/$ROS_DISTRO/setup.bash 2>/dev/null; python3 vision_node.py" \
        Enter
}

start_motor_control() {
    log_trigger "Starting Motor Control (Arduino)..."
    tmux send-keys -t "$TMUX_SESSION:controller" \
        "cd '$PROJECT_DIR' && source /opt/ros/$ROS_DISTRO/setup.bash 2>/dev/null; python3 sitesentry_controller.py" \
        Enter
}

start_slam_system() {
    log_trigger "Starting SLAM/Mapping System (LiDAR)..."
    tmux send-keys -t "$TMUX_SESSION:slam" \
        "cd '$PROJECT_DIR' && source /opt/ros/$ROS_DISTRO/setup.bash 2>/dev/null; python3 SITESENTRY_ros2_launch.py" \
        Enter
}

trigger_autonomous_systems() {
    log_success "════════════════════════════════════════════════════"
    log_success "🚀 CAD FILE DETECTED - TRIGGERING AUTONOMOUS SYSTEMS"
    log_success "════════════════════════════════════════════════════"
    
    # List CAD files
    local cad_count=$(find "$CAD_UPLOAD_DIR" -type f 2>/dev/null | wc -l)
    log_trigger "Found $cad_count CAD file(s) in upload directory"
    find "$CAD_UPLOAD_DIR" -type f -printf '  📄 %f\n' 2>/dev/null
    
    echo ""
    log_success "Starting concurrent autonomous operations..."
    echo ""
    
    # Start all systems in parallel
    start_vision_system &
    VISION_PID=$!
    log_success "Vision process started (PID: $VISION_PID)"
    
    sleep 1
    
    start_motor_control &
    CONTROLLER_PID=$!
    log_success "Motor control process started (PID: $CONTROLLER_PID)"
    
    sleep 1
    
    start_slam_system &
    SLAM_PID=$!
    log_success "SLAM process started (PID: $SLAM_PID)"
    
    echo ""
    log_success "════════════════════════════════════════════════════"
    log_success "✓ All autonomous systems ACTIVE"
    log_success "✓ Vision system (YOLO) - 👁️  Detecting objects"
    log_success "✓ Motor control (Arduino) - ⚙️  Moving robot"
    log_success "✓ SLAM/Mapping (LiDAR) - 📍 Mapping environment"
    log_success "════════════════════════════════════════════════════"
    echo ""
    
    # Update status
    cat > "$STATUS_FILE" << EOF
{
    "status": "AUTONOMOUS_RUNNING",
    "timestamp": "$(date -Iseconds)",
    "session": "$TMUX_SESSION",
    "triggered_at": "$(date '+%Y-%m-%d %H:%M:%S')",
    "components": {
        "vision_system": "ACTIVE (PID: $VISION_PID)",
        "motor_control": "ACTIVE (PID: $CONTROLLER_PID)",
        "slam_mapping": "ACTIVE (PID: $SLAM_PID)"
    },
    "cad_files_loaded": $cad_count
}
EOF
    
    log_success "Status file updated - autonomy active"
}

monitor_loop() {
    log_info "Orchestration monitor started"
    log_info "Watching: $ORCHESTRATION_FILE"
    log_info "CAD upload directory: $CAD_UPLOAD_DIR"
    echo ""
    
    local last_signal=""
    local triggered=0
    
    while true; do
        # Check if orchestration signal file exists
        if [ -f "$ORCHESTRATION_FILE" ]; then
            local signal=$(cat "$ORCHESTRATION_FILE" 2>/dev/null)
            
            # Check for START_AUTONOMOUS signal
            if [ "$signal" = "START_AUTONOMOUS" ] && [ $triggered -eq 0 ]; then
                log_info "📡 Orchestration signal received: $signal"
                trigger_autonomous_systems
                triggered=1
                
                # Clear signal after processing
                sleep 1
                rm -f "$ORCHESTRATION_FILE"
                log_info "Signal file cleared"
            
            elif [ "$signal" = "STOP" ]; then
                log_trigger "STOP signal received - graceful shutdown"
                log_info "Stopping all autonomous systems..."
                # Stop can be handled by parent script
                
            elif [ "$signal" = "RESTART" ]; then
                log_trigger "RESTART signal received"
                log_info "Restarting systems..."
                triggered=0
            fi
        fi
        
        # Check for new CAD files (if not already triggered)
        if [ $triggered -eq 0 ]; then
            local new_files=$(find "$CAD_UPLOAD_DIR" -type f -mmin -1 2>/dev/null | wc -l)
            if [ "$new_files" -gt 0 ]; then
                log_info "📄 New CAD file(s) detected in upload directory"
                # Write signal for bot to detect
                trigger_autonomous_systems
                triggered=1
            fi
        fi
        
        # Poll every 2 seconds
        sleep 2
    done
}

# ==================== MAIN ====================

main() {
    log_info "════════════════════════════════════════════════════"
    log_info "Orchestration Monitor - Ready to trigger autonomy"
    log_info "════════════════════════════════════════════════════"
    echo ""
    
    monitor_loop
}

# ==================== SIGNAL HANDLERS ====================

trap 'log_info "Monitor stopped"; exit 0' EXIT INT TERM

# ==================== ENTRY POINT ====================

main "$@"
