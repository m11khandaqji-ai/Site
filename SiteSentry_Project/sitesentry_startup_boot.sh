#!/bin/bash

#############################################################################
# 🤖 SITESENTRY ROBOT - SYSTEM BOOT STARTUP SCRIPT
# 
# Purpose: Automatically initialize and start all robot components on boot
# Usage: 
#   - Manual: bash sitesentry_startup_boot.sh
#   - Auto: @reboot in crontab (see setup instructions below)
#
# Hardware Config (from SITESENTRY_YOUR_PINS_arduino.cpp):
#   - Arduino Mega 2560 (USB: /dev/ttyUSB0 or /dev/ttyACM0)
#   - 4 Encoders, 2 Ultrasonic, MPU6050 IMU, 2 DC Motors
#   - Camera input (USB/CSI)
#   - LiDAR (SPI/I2C)
#############################################################################

# ==================== CONFIGURATION ====================

PROJECT_DIR="/home/fablab5/Desktop/SiteSentry_Project"
LOG_DIR="$PROJECT_DIR/logs"
LOG_FILE="$LOG_DIR/sitesentry_startup_$(date +%Y%m%d_%H%M%S).log"
PID_FILE="$PROJECT_DIR/sitesentry.pid"
ARDUINO_BAUD=115200
ROS_DISTRO="humble"  # Change if using foxy, galactic, etc.

# Arduino USB ports (in order of preference)
ARDUINO_PORTS=("/dev/ttyACM0" "/dev/ttyUSB0" "/dev/ttyACM1" "/dev/ttyUSB1")

# ==================== COLOR OUTPUT ====================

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

# ==================== SETUP FUNCTIONS ====================

setup_environment() {
    log_section "Setting up Environment"
    
    # Create logs directory
    mkdir -p "$LOG_DIR"
    
    # Export ROS 2 environment variables
    if [ -f "/opt/ros/$ROS_DISTRO/setup.bash" ]; then
        source "/opt/ros/$ROS_DISTRO/setup.bash"
        log_success "ROS 2 ($ROS_DISTRO) environment sourced"
    else
        log_error "ROS 2 setup file not found: /opt/ros/$ROS_DISTRO/setup.bash"
        log_info "Available ROS distributions:"
        ls -d /opt/ros/*/ 2>/dev/null | sed 's|/opt/ros/||g' | sed 's|/||g' | tee -a "$LOG_FILE"
        return 1
    fi
    
    # Source ROS 2 workspace (if exists)
    if [ -f "$PROJECT_DIR/ros2_ws/install/setup.bash" ]; then
        source "$PROJECT_DIR/ros2_ws/install/setup.bash"
        log_success "Local ROS 2 workspace sourced"
    fi
    
    # Set environment variables
    export ROS_DOMAIN_ID=30
    export PYTHONUNBUFFERED=1
    export PATH="$PROJECT_DIR:$PATH"
    
    cd "$PROJECT_DIR"
    log_success "Working directory: $(pwd)"
    
    return 0
}

check_dependencies() {
    log_section "Checking System Dependencies"
    
    local missing_deps=0
    
    # Check Python 3
    if command -v python3 &> /dev/null; then
        local py_version=$(python3 --version 2>&1 | awk '{print $2}')
        log_success "Python 3 found: $py_version"
    else
        log_error "Python 3 not found"
        missing_deps=1
    fi
    
    # Check ROS 2 CLI
    if command -v ros2 &> /dev/null; then
        log_success "ROS 2 CLI found"
    else
        log_error "ROS 2 CLI not found"
        missing_deps=1
    fi
    
    # Check USB tools
    if command -v lsusb &> /dev/null; then
        log_success "lsusb found (for USB device detection)"
    else
        log_warning "lsusb not found (optional)"
    fi
    
    # Check Python packages
    check_python_package "rclpy" "ROS 2 Python client"
    check_python_package "cv2" "OpenCV"
    check_python_package "ultralytics" "YOLO"
    check_python_package "numpy" "NumPy"
    
    # Check model files
    if [ -f "$PROJECT_DIR/best.pt" ]; then
        log_success "YOLO model found: best.pt"
    else
        log_warning "YOLO model not found: best.pt"
    fi
    
    if [ -f "$PROJECT_DIR/yolov8n.pt" ]; then
        log_success "YOLOv8 model found: yolov8n.pt"
    else
        log_warning "YOLOv8 model not found (optional)"
    fi
    
    return $missing_deps
}

check_python_package() {
    local package=$1
    local display_name=$2
    
    if python3 -c "import $package" 2>/dev/null; then
        log_success "Python package found: $display_name ($package)"
    else
        log_warning "Python package missing: $display_name ($package)"
    fi
}

find_arduino_port() {
    log_section "Detecting Arduino"
    
    log_info "Checking for Arduino on serial ports..."
    
    for port in "${ARDUINO_PORTS[@]}"; do
        if [ -e "$port" ]; then
            log_success "Arduino detected at: $port"
            echo "$port"
            return 0
        fi
    done
    
    log_warning "Arduino not found on standard ports"
    log_info "Checking all /dev/tty* devices:"
    
    local tty_devices=$(ls -1 /dev/tty* 2>/dev/null | grep -E "(USB|ACM)" | head -5)
    if [ -n "$tty_devices" ]; then
        log_info "Available devices:"
        echo "$tty_devices" | tee -a "$LOG_FILE"
        
        local first_port=$(echo "$tty_devices" | head -1)
        log_warning "Using first available port: $first_port"
        echo "$first_port"
        return 0
    fi
    
    log_error "No serial ports found!"
    log_info "TROUBLESHOOTING:"
    log_info "  1. Check Arduino is plugged in (USB)"
    log_info "  2. Run: lsusb (to list USB devices)"
    log_info "  3. Check permissions: sudo usermod -a -G dialout \$USER"
    log_info "  4. Restart after adding user to dialout group"
    
    return 1
}

check_usb_permission() {
    log_section "Checking USB Permissions"
    
    local arduino_port=$1
    
    if [ ! -e "$arduino_port" ]; then
        log_error "Serial port $arduino_port does not exist"
        return 1
    fi
    
    if [ -r "$arduino_port" ] && [ -w "$arduino_port" ]; then
        log_success "USB port has read/write permissions"
        return 0
    else
        log_error "USB port $arduino_port has no read/write permissions"
        log_warning "Run: sudo usermod -a -G dialout \$USER"
        log_warning "Then logout and login again"
        return 1
    fi
}

wait_for_arduino() {
    local arduino_port=$1
    local timeout=10
    local elapsed=0
    
    log_info "Waiting for Arduino to be ready... (timeout: ${timeout}s)"
    
    while [ $elapsed -lt $timeout ]; do
        if [ -e "$arduino_port" ]; then
            sleep 1  # Extra delay for Arduino bootloader
            log_success "Arduino is ready!"
            return 0
        fi
        
        elapsed=$((elapsed + 1))
        echo -n "." | tee -a "$LOG_FILE"
        sleep 1
    done
    
    echo "" | tee -a "$LOG_FILE"
    log_error "Arduino not ready after ${timeout}s"
    return 1
}

start_micro_ros_agent() {
    local arduino_port=$1
    
    log_section "Starting Micro-ROS Agent (Arduino Bridge)"
    
    if ! command -v micro_ros_agent &> /dev/null; then
        log_error "micro_ros_agent not found!"
        log_info "Install with: sudo apt install ros-$ROS_DISTRO-micro-ros-agent"
        return 1
    fi
    
    log_info "Launching micro-ROS agent on port: $arduino_port"
    
    # Start micro-ROS agent in background
    nohup micro_ros_agent serial --dev "$arduino_port" -b $ARDUINO_BAUD \
        > "$LOG_DIR/micro_ros_agent.log" 2>&1 &
    
    local agent_pid=$!
    log_success "Micro-ROS agent started (PID: $agent_pid)"
    
    sleep 3  # Wait for agent to initialize
    
    # Verify agent is running
    if kill -0 $agent_pid 2>/dev/null; then
        log_success "Micro-ROS agent is running"
        return 0
    else
        log_error "Micro-ROS agent failed to start"
        cat "$LOG_DIR/micro_ros_agent.log" | tee -a "$LOG_FILE"
        return 1
    fi
}

start_vision_node() {
    log_section "Starting Vision System (YOLO Detection)"
    
    if [ ! -f "$PROJECT_DIR/vision_node.py" ] && [ ! -f "$PROJECT_DIR/SITESENTRY_vision_system.py" ]; then
        log_warning "Vision node not found, skipping"
        return 1
    fi
    
    local vision_script
    if [ -f "$PROJECT_DIR/vision_node.py" ]; then
        vision_script="$PROJECT_DIR/vision_node.py"
    else
        vision_script="$PROJECT_DIR/SITESENTRY_vision_system.py"
    fi
    
    log_info "Launching vision node: $(basename $vision_script)"
    
    nohup python3 "$vision_script" \
        > "$LOG_DIR/vision_node.log" 2>&1 &
    
    local vision_pid=$!
    log_success "Vision node started (PID: $vision_pid)"
    
    sleep 2
    
    if kill -0 $vision_pid 2>/dev/null; then
        log_success "Vision node is running"
        return 0
    else
        log_warning "Vision node may have exited"
        tail -5 "$LOG_DIR/vision_node.log" | tee -a "$LOG_FILE"
        return 1
    fi
}

start_dashboard_node() {
    log_section "Starting Dashboard Node (Alert Listener)"
    
    if [ ! -f "$PROJECT_DIR/dashboard_node.py" ]; then
        log_warning "Dashboard node not found, skipping"
        return 1
    fi
    
    log_info "Launching dashboard node"
    
    nohup python3 "$PROJECT_DIR/dashboard_node.py" \
        > "$LOG_DIR/dashboard_node.log" 2>&1 &
    
    local dashboard_pid=$!
    log_success "Dashboard node started (PID: $dashboard_pid)"
    
    sleep 1
    
    if kill -0 $dashboard_pid 2>/dev/null; then
        log_success "Dashboard node is running"
        return 0
    else
        log_warning "Dashboard node may have exited"
        return 1
    fi
}

start_telegram_bot() {
    log_section "Starting Telegram Bot (Optional)"
    
    if [ ! -f "$PROJECT_DIR/telegram_bot.py" ]; then
        log_warning "Telegram bot not found, skipping"
        return 0
    fi
    
    # Check if bot is configured (has API keys)
    if ! grep -q "TOKEN" "$PROJECT_DIR/telegram_bot.py" 2>/dev/null; then
        log_warning "Telegram bot not configured (no TOKEN), skipping"
        return 0
    fi
    
    log_info "Launching Telegram bot"
    
    nohup python3 "$PROJECT_DIR/telegram_bot.py" \
        > "$LOG_DIR/telegram_bot.log" 2>&1 &
    
    local bot_pid=$!
    log_success "Telegram bot started (PID: $bot_pid)"
    
    return 0
}

start_web_dashboard() {
    log_section "Starting Web Dashboard Server (Port 8080)"
    
    if [ ! -f "$PROJECT_DIR/web_dashboard.html" ]; then
        log_warning "Web dashboard not found, skipping"
        return 1
    fi
    
    log_info "Starting HTTP server in project directory"
    
    nohup python3 -m http.server 8080 \
        > "$LOG_DIR/web_dashboard.log" 2>&1 &
    
    local web_pid=$!
    log_success "Web dashboard started (PID: $web_pid)"
    
    log_info "Web Dashboard URL: http://localhost:8080/web_dashboard.html"
    
    sleep 1
    
    if kill -0 $web_pid 2>/dev/null; then
        log_success "Web dashboard is running"
        return 0
    else
        log_warning "Web dashboard may have issues"
        return 1
    fi
}

save_pids() {
    log_section "Saving Process Information"
    
    echo "$(date '+%Y-%m-%d %H:%M:%S')" > "$PID_FILE"
    echo "STARTED_BY: $USER" >> "$PID_FILE"
    ps aux | grep -E "(micro_ros_agent|vision_node|dashboard_node|telegram_bot|http.server)" | grep -v grep >> "$PID_FILE"
    
    log_success "Process information saved to: $PID_FILE"
}

generate_startup_report() {
    log_section "SITESENTRY ROBOT - STARTUP REPORT"
    
    log_msg ""
    log_msg "╔════════════════════════════════════════════════════╗"
    log_msg "║        🤖 SITESENTRY SYSTEM INITIALIZED 🤖        ║"
    log_msg "╚════════════════════════════════════════════════════╝"
    log_msg ""
    
    log_msg "📊 SYSTEM STATUS:"
    log_msg "  • Project Directory: $PROJECT_DIR"
    log_msg "  • Log File: $LOG_FILE"
    log_msg "  • ROS Distro: $ROS_DISTRO"
    log_msg "  • ROS Domain ID: $ROS_DOMAIN_ID"
    log_msg ""
    
    log_msg "🔧 RUNNING COMPONENTS:"
    
    if pgrep -f "micro_ros_agent" > /dev/null; then
        log_msg "  ✓ Micro-ROS Agent (Arduino Bridge)"
    else
        log_msg "  ✗ Micro-ROS Agent"
    fi
    
    if pgrep -f "vision_node" > /dev/null; then
        log_msg "  ✓ Vision Node (YOLO Detection)"
    else
        log_msg "  ✗ Vision Node"
    fi
    
    if pgrep -f "dashboard_node" > /dev/null; then
        log_msg "  ✓ Dashboard Node (Alert Listener)"
    else
        log_msg "  ✗ Dashboard Node"
    fi
    
    if pgrep -f "telegram_bot" > /dev/null; then
        log_msg "  ✓ Telegram Bot"
    else
        log_msg "  ◯ Telegram Bot (not configured)"
    fi
    
    if pgrep -f "http.server" > /dev/null; then
        log_msg "  ✓ Web Dashboard (Port 8080)"
    else
        log_msg "  ✗ Web Dashboard"
    fi
    
    log_msg ""
    log_msg "🌐 ACCESS POINTS:"
    log_msg "  • Web Dashboard: http://localhost:8080/web_dashboard.html"
    log_msg "  • ROS Topics: ros2 topic list"
    log_msg "  • ROS Services: ros2 service list"
    log_msg ""
    
    log_msg "📁 LOG FILES:"
    log_msg "  • Startup Log: $LOG_FILE"
    log_msg "  • Micro-ROS Log: $LOG_DIR/micro_ros_agent.log"
    log_msg "  • Vision Log: $LOG_DIR/vision_node.log"
    log_msg "  • Dashboard Log: $LOG_DIR/dashboard_node.log"
    log_msg "  • Web Dashboard Log: $LOG_DIR/web_dashboard.log"
    log_msg ""
    
    log_msg "🛑 TO STOP ALL COMPONENTS:"
    log_msg "  bash $PROJECT_DIR/sitesentry_stop.sh"
    log_msg ""
    
    log_msg "🔄 TO MONITOR LOGS IN REAL-TIME:"
    log_msg "  tail -f $LOG_FILE"
    log_msg ""
    
    log_msg "═══════════════════════════════════════════════════"
}

# ==================== MAIN EXECUTION ====================

main() {
    # Check if running with sudo (needed for some operations)
    if [ "$EUID" -ne 0 ] && [ -n "$SUDO_USER" ]; then
        PROJECT_DIR="/home/$SUDO_USER/Desktop/SiteSentry_Project"
        LOG_DIR="$PROJECT_DIR/logs"
    fi
    
    clear
    echo -e "${CYAN}"
    echo "╔════════════════════════════════════════════════════╗"
    echo "║     🤖 SITESENTRY ROBOT SYSTEM - BOOT STARTUP 🤖  ║"
    echo "╚════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    # Ensure log directory exists
    mkdir -p "$LOG_DIR"
    
    # Setup environment
    if ! setup_environment; then
        log_error "Environment setup failed"
        exit 1
    fi
    
    # Check dependencies
    if ! check_dependencies; then
        log_warning "Some dependencies are missing (but continuing...)"
    fi
    
    # Find Arduino
    ARDUINO_PORT=$(find_arduino_port)
    if [ -z "$ARDUINO_PORT" ]; then
        log_error "Cannot proceed without Arduino"
        exit 1
    fi
    
    # Check USB permissions
    if ! check_usb_permission "$ARDUINO_PORT"; then
        log_error "Cannot access Arduino"
        exit 1
    fi
    
    # Wait for Arduino
    if ! wait_for_arduino "$ARDUINO_PORT"; then
        log_warning "Arduino detection timed out (continuing...)"
    fi
    
    # Start all components
    start_micro_ros_agent "$ARDUINO_PORT" || log_warning "Micro-ROS agent start had issues"
    start_vision_node || log_warning "Vision node start had issues"
    start_dashboard_node || log_warning "Dashboard node start had issues"
    start_telegram_bot  # Optional
    start_web_dashboard || log_warning "Web dashboard start had issues"
    
    # Save PIDs
    save_pids
    
    # Generate report
    generate_startup_report
    
    log_success "Startup sequence complete!"
}

# ==================== SCRIPT ENTRY ====================

if [ "${BASH_SOURCE[0]}" == "${0}" ]; then
    main "$@"
fi
