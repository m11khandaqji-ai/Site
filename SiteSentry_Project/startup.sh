#!/bin/bash

#############################################################################
# 🤖 SiteSentry Autonomous Robot - Master Orchestration Script
#
# PURPOSE: Complete automation pipeline orchestration
#   1. Initialize environment (ROS 2, Docker, etc.)
#   2. Start Telegram bot listener
#   3. Monitor for CAD file uploads
#   4. Trigger concurrent autonomous systems upon CAD receipt
#   5. Manage all processes with clean lifecycle
#
# USAGE: bash startup.sh [OPTIONS]
#   - No args: Full autonomous operation
#   - --demo: Demo mode (simulated)
#   - --stop: Stop all processes
#   - --status: Show current status
#
# PROCESS MANAGEMENT: Uses tmux for session management
#   - All processes run in named tmux windows
#   - Easy monitoring and individual process control
#   - Graceful shutdown with cleanup
#
#############################################################################

# ==================== CONFIGURATION ====================

PROJECT_DIR="/home/fablab5/Desktop/SiteSentry_Project"
LOG_DIR="$PROJECT_DIR/logs"
CONFIG_DIR="$PROJECT_DIR/.config"
STATUS_FILE="$PROJECT_DIR/.robot_status"
ORCHESTRATION_FILE="$PROJECT_DIR/.orchestration_signal"
CAD_UPLOAD_DIR="$PROJECT_DIR/cad_files"
TMUX_SESSION="sitesentry_robot"
PID_FILE="$PROJECT_DIR/.sitesentry.pid"

# ROS 2 Configuration
ROS_DISTRO="humble"
DOCKER_CONTAINER="ros2_robot"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
NC='\033[0m'

# ==================== UTILITY FUNCTIONS ====================

log_msg() {
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    local level=$1
    shift
    local msg="$@"
    echo -e "[${timestamp}] ${level} ${msg}" | tee -a "$LOG_DIR/orchestration.log"
}

log_info() { log_msg "${BLUE}[INFO]${NC}" "$@"; }
log_success() { log_msg "${GREEN}[✓]${NC}" "$@"; }
log_error() { log_msg "${RED}[✗]${NC}" "$@"; }
log_warning() { log_msg "${YELLOW}[!]${NC}" "$@"; }
log_section() {
    echo -e "\n${CYAN}════════════════════════════════════════════════════${NC}"
    echo -e "${CYAN}$1${NC}"
    echo -e "${CYAN}════════════════════════════════════════════════════${NC}\n" | tee -a "$LOG_DIR/orchestration.log"
}

print_banner() {
    echo -e "${MAGENTA}"
    echo "╔════════════════════════════════════════════════════╗"
    echo "║  🤖  SITESENTRY AUTONOMOUS ROBOT ORCHESTRATOR  🤖  ║"
    echo "║     Master Orchestration & Automation System       ║"
    echo "╚════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

# ==================== SETUP FUNCTIONS ====================

setup_environment() {
    log_section "Initializing Environment"
    
    # Create necessary directories
    mkdir -p "$LOG_DIR" "$CONFIG_DIR" "$CAD_UPLOAD_DIR"
    
    # Initialize status file
    cat > "$STATUS_FILE" << EOF
{
    "status": "INITIALIZING",
    "timestamp": "$(date -Iseconds)",
    "session": "$TMUX_SESSION",
    "components": {
        "telegram_bot": "pending",
        "ros_nodes": "pending",
        "vision_system": "pending",
        "motor_control": "pending",
        "lidar_slam": "pending"
    }
}
EOF
    
    log_success "Directories created: $LOG_DIR, $CONFIG_DIR, $CAD_UPLOAD_DIR"
    log_success "Status file initialized"
}

check_dependencies() {
    log_section "Checking System Dependencies"
    
    local missing=0
    
    # Check Python 3
    if command -v python3 &>/dev/null; then
        local py_version=$(python3 --version 2>&1 | awk '{print $2}')
        log_success "Python 3 found: $py_version"
    else
        log_error "Python 3 not found"
        missing=1
    fi
    
    # Check tmux
    if command -v tmux &>/dev/null; then
        log_success "tmux found"
    else
        log_warning "tmux not found - installing..."
        sudo apt-get install -y tmux &>/dev/null
        if command -v tmux &>/dev/null; then
            log_success "tmux installed"
        else
            log_error "Failed to install tmux"
            missing=1
        fi
    fi
    
    # Check Docker
    if command -v docker &>/dev/null; then
        log_success "Docker found"
    else
        log_warning "Docker not found - some features may be unavailable"
    fi
    
    # Check Python packages
    check_python_package "telegram" "python-telegram-bot"
    check_python_package "cv2" "OpenCV"
    check_python_package "ultralytics" "YOLO"
    check_python_package "requests" "requests"
    
    return $missing
}

check_python_package() {
    local package=$1
    local display_name=$2
    
    if python3 -c "import $package" 2>/dev/null; then
        log_success "Python package found: $display_name"
    else
        log_warning "Python package missing: $display_name (optional)"
    fi
}

start_tmux_session() {
    log_section "Starting tmux Session"
    
    # Kill existing session if running
    if tmux has-session -t "$TMUX_SESSION" 2>/dev/null; then
        log_warning "Existing session found, killing it..."
        tmux kill-session -t "$TMUX_SESSION"
        sleep 1
    fi
    
    # Create new session with multiple windows
    tmux new-session -d -s "$TMUX_SESSION" -n "master"
    log_success "tmux session created: $TMUX_SESSION"
    
    # Create windows for each component
    tmux new-window -t "$TMUX_SESSION" -n "telegram"
    tmux new-window -t "$TMUX_SESSION" -n "vision"
    tmux new-window -t "$TMUX_SESSION" -n "controller"
    tmux new-window -t "$TMUX_SESSION" -n "slam"
    tmux new-window -t "$TMUX_SESSION" -n "monitor"
    tmux new-window -t "$TMUX_SESSION" -n "logs"
    
    log_success "Windows created: telegram, vision, controller, slam, monitor, logs"
}

# ==================== BOT & ORCHESTRATION ====================

start_telegram_bot() {
    log_section "Starting Telegram Bot Orchestrator"
    
    if [ ! -f "$PROJECT_DIR/telegram_bot_orchestrator.py" ]; then
        log_error "telegram_bot_orchestrator.py not found"
        return 1
    fi
    
    # Start bot in tmux window
    tmux send-keys -t "$TMUX_SESSION:telegram" \
        "cd '$PROJECT_DIR' && python3 telegram_bot_orchestrator.py" \
        Enter
    
    sleep 3
    log_success "Telegram bot started in tmux:telegram"
}

monitor_orchestration_signal() {
    log_section "Starting Orchestration Monitor"
    
    # Start file monitoring in background
    tmux send-keys -t "$TMUX_SESSION:monitor" \
        "bash $PROJECT_DIR/monitor_orchestration.sh" \
        Enter
    
    sleep 1
    log_success "Orchestration monitor started"
}

# ==================== AUTONOMOUS SYSTEMS ====================

start_vision_system() {
    log_section "Starting Computer Vision System (YOLO)"
    
    if [ ! -f "$PROJECT_DIR/vision_node.py" ]; then
        log_error "vision_node.py not found"
        return 1
    fi
    
    tmux send-keys -t "$TMUX_SESSION:vision" \
        "cd '$PROJECT_DIR' && source /opt/ros/$ROS_DISTRO/setup.bash && python3 vision_node.py" \
        Enter
    
    sleep 2
    log_success "Vision system (YOLO) started"
}

start_motor_control() {
    log_section "Starting Motor Control (Arduino)"
    
    if [ ! -f "$PROJECT_DIR/sitesentry_controller.py" ]; then
        log_error "sitesentry_controller.py not found"
        return 1
    fi
    
    tmux send-keys -t "$TMUX_SESSION:controller" \
        "cd '$PROJECT_DIR' && source /opt/ros/$ROS_DISTRO/setup.bash && python3 sitesentry_controller.py" \
        Enter
    
    sleep 2
    log_success "Motor control system started"
}

start_slam_system() {
    log_section "Starting SLAM/Mapping System (LiDAR)"
    
    if [ ! -f "$PROJECT_DIR/SITESENTRY_ros2_launch.py" ]; then
        log_error "SITESENTRY_ros2_launch.py not found"
        return 1
    fi
    
    tmux send-keys -t "$TMUX_SESSION:slam" \
        "cd '$PROJECT_DIR' && source /opt/ros/$ROS_DISTRO/setup.bash && python3 SITESENTRY_ros2_launch.py" \
        Enter
    
    sleep 2
    log_success "SLAM/Mapping system started"
}

start_all_autonomous_systems() {
    log_section "🚀 TRIGGERING ALL AUTONOMOUS SYSTEMS"
    
    log_info "Starting concurrent autonomous operations..."
    
    # Start all systems in parallel
    start_vision_system &
    VISION_PID=$!
    
    start_motor_control &
    CONTROLLER_PID=$!
    
    start_slam_system &
    SLAM_PID=$!
    
    # Wait for all to initialize
    wait
    
    log_success "✓ All autonomous systems initialized"
    log_success "✓ Vision system (YOLO) - Active"
    log_success "✓ Motor control (Arduino) - Active"
    log_success "✓ SLAM/Mapping (LiDAR) - Active"
    
    update_status "AUTONOMOUS_RUNNING"
}

# ==================== STATUS & MONITORING ====================

update_status() {
    local new_status=$1
    
    cat > "$STATUS_FILE" << EOF
{
    "status": "$new_status",
    "timestamp": "$(date -Iseconds)",
    "session": "$TMUX_SESSION",
    "pid": $$,
    "cad_directory": "$CAD_UPLOAD_DIR"
}
EOF
}

show_status() {
    log_section "Current System Status"
    
    if [ -f "$STATUS_FILE" ]; then
        cat "$STATUS_FILE" | python3 -m json.tool 2>/dev/null || cat "$STATUS_FILE"
    else
        log_warning "Status file not found"
    fi
    
    echo ""
    log_info "Tmux session: $TMUX_SESSION"
    tmux list-windows -t "$TMUX_SESSION"
}

show_logs() {
    log_section "Live Logs"
    
    tmux send-keys -t "$TMUX_SESSION:logs" \
        "cd '$PROJECT_DIR/logs' && tail -f orchestration.log telegram_bot.log" \
        Enter
}

# ==================== CLEANUP & SHUTDOWN ====================

cleanup() {
    log_section "🛑 Shutting Down SiteSentry Robot"
    
    log_info "Stopping all processes..."
    
    # Kill tmux session (all children)
    if tmux has-session -t "$TMUX_SESSION" 2>/dev/null; then
        tmux kill-session -t "$TMUX_SESSION"
        log_success "tmux session terminated"
    fi
    
    # Clean up signal files
    rm -f "$ORCHESTRATION_FILE"
    
    update_status "SHUTDOWN"
    
    log_success "✓ All processes stopped"
    log_success "✓ Cleanup complete"
}

trap cleanup EXIT INT TERM

# ==================== MAIN EXECUTION ====================

main() {
    print_banner
    
    cd "$PROJECT_DIR" || exit 1
    
    # Parse command line arguments
    case "${1:-}" in
        --demo)
            log_info "Starting in DEMO MODE (simulated)"
            setup_environment
            start_tmux_session
            update_status "DEMO_MODE"
            # Show status and keep session open
            show_status
            tmux attach-session -t "$TMUX_SESSION"
            ;;
        
        --status)
            show_status
            ;;
        
        --stop)
            cleanup
            ;;
        
        --logs)
            setup_environment
            start_tmux_session
            show_logs
            tmux attach-session -t "$TMUX_SESSION"
            ;;
        
        *)
            # FULL AUTONOMOUS OPERATION
            log_info "Starting FULL AUTONOMOUS OPERATION"
            
            # Phase 1: Setup
            setup_environment
            check_dependencies
            start_tmux_session
            
            # Phase 2: Start bot and wait for trigger
            update_status "BOT_WAITING"
            start_telegram_bot
            
            # Phase 3: Monitor for orchestration signal
            monitor_orchestration_signal
            
            # Phase 4: Attach to tmux (user can see everything)
            log_section "🟢 SYSTEM ONLINE - Awaiting Telegram Trigger"
            log_info "To see processes: tmux attach-session -t $TMUX_SESSION"
            log_info "To stop: Press Ctrl+C or run: bash startup.sh --stop"
            log_info "To check status: bash startup.sh --status"
            
            # Keep script running
            tmux attach-session -t "$TMUX_SESSION"
            ;;
    esac
}

# ==================== ENTRY POINT ====================

main "$@"
