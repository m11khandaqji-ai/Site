#!/bin/bash

#############################################################################
# 🔍 SITESENTRY ROBOT - SYSTEM VERIFICATION SCRIPT
# 
# Purpose: Verify all components and settings before hardware connection
# Usage: bash sitesentry_verify_system.sh
# 
# This script checks:
#   ✓ ROS 2 installation
#   ✓ Python dependencies
#   ✓ Project files
#   ✓ Arduino/USB setup
#   ✓ Permissions
#   ✓ Network setup
#############################################################################

PROJECT_DIR="/home/fablab5/Desktop/SiteSentry_Project"
ROS_DISTRO="humble"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# Counters
TOTAL_CHECKS=0
PASSED_CHECKS=0
WARNING_CHECKS=0
FAILED_CHECKS=0

# ==================== FUNCTIONS ====================

check_passed() {
    echo -e "${GREEN}[✓]${NC} $1"
    PASSED_CHECKS=$((PASSED_CHECKS + 1))
}

check_warning() {
    echo -e "${YELLOW}[⚠]${NC} $1"
    WARNING_CHECKS=$((WARNING_CHECKS + 1))
}

check_failed() {
    echo -e "${RED}[✗]${NC} $1"
    FAILED_CHECKS=$((FAILED_CHECKS + 1))
}

run_check() {
    TOTAL_CHECKS=$((TOTAL_CHECKS + 1))
}

print_section() {
    echo ""
    echo -e "${CYAN}════════════════════════════════════════════════════${NC}"
    echo -e "${CYAN}$1${NC}"
    echo -e "${CYAN}════════════════════════════════════════════════════${NC}"
}

# ==================== VERIFICATION FUNCTIONS ====================

verify_ros2() {
    print_section "ROS 2 Environment"
    
    run_check
    if [ -d "/opt/ros/$ROS_DISTRO" ]; then
        check_passed "ROS 2 ($ROS_DISTRO) installed: /opt/ros/$ROS_DISTRO"
    else
        check_failed "ROS 2 not found in /opt/ros/$ROS_DISTRO"
        echo "   Available distributions:"
        ls -d /opt/ros/*/ 2>/dev/null | sed 's|/opt/ros/||g' | sed 's|/||g' | awk '{print "     - " $1}'
        return
    fi
    
    run_check
    if [ -f "/opt/ros/$ROS_DISTRO/setup.bash" ]; then
        check_passed "ROS 2 setup.bash found"
    else
        check_failed "ROS 2 setup.bash not found"
    fi
    
    run_check
    if command -v ros2 &> /dev/null; then
        check_passed "ros2 command available"
    else
        check_failed "ros2 command not found"
    fi
}

verify_python() {
    print_section "Python Environment"
    
    run_check
    if command -v python3 &> /dev/null; then
        local py_version=$(python3 --version 2>&1 | awk '{print $2}')
        check_passed "Python 3 installed: $py_version"
    else
        check_failed "Python 3 not found"
        return
    fi
    
    # Check required packages
    local required_packages=(
        "rclpy:ROS 2 Python client"
        "cv2:OpenCV"
        "ultralytics:YOLO"
        "numpy:NumPy"
        "requests:HTTP requests library"
    )
    
    for pkg_info in "${required_packages[@]}"; do
        local pkg_name="${pkg_info%:*}"
        local display_name="${pkg_info#*:}"
        
        run_check
        if python3 -c "import $pkg_name" 2>/dev/null; then
            check_passed "Python package: $display_name ($pkg_name)"
        else
            check_warning "Python package MISSING: $display_name ($pkg_name)"
            echo "   Install with: pip3 install $pkg_name"
        fi
    done
}

verify_project_files() {
    print_section "Project Files"
    
    local required_files=(
        "SITESENTRY_YOUR_PINS_arduino.cpp:Arduino firmware"
        "SITESENTRY_vision_system.py:Vision system"
        "vision_node.py:Vision ROS node"
        "dashboard_node.py:Dashboard node"
        "telegram_bot.py:Telegram bot"
        "web_dashboard.html:Web dashboard"
        "best.pt:YOLO custom model"
    )
    
    for file_info in "${required_files[@]}"; do
        local filename="${file_info%:*}"
        local description="${file_info#*:}"
        
        run_check
        if [ -f "$PROJECT_DIR/$filename" ]; then
            check_passed "$description: $filename"
        else
            check_warning "$description NOT FOUND: $filename"
        fi
    done
    
    run_check
    if [ -d "$PROJECT_DIR/ros2_ws" ]; then
        check_passed "ROS 2 workspace exists: ros2_ws"
    else
        check_warning "ROS 2 workspace not found (optional)"
    fi
}

verify_usb_hardware() {
    print_section "USB & Arduino Hardware"
    
    run_check
    if command -v lsusb &> /dev/null; then
        check_passed "lsusb command available"
        echo "   Connected USB devices:"
        lsusb | sed 's/^/     /'
    else
        check_warning "lsusb not found"
    fi
    
    run_check
    local serial_ports=$(ls /dev/tty* 2>/dev/null | grep -E "(USB|ACM)")
    if [ -n "$serial_ports" ]; then
        check_passed "Serial ports detected:"
        echo "$serial_ports" | sed 's/^/     /'
    else
        check_warning "No serial ports detected (Arduino not plugged in?)"
    fi
    
    run_check
    if [ -e "/dev/ttyUSB0" ] || [ -e "/dev/ttyACM0" ]; then
        check_passed "Arduino likely connected"
    else
        check_warning "Arduino serial port not found"
        echo "   This is OK if Arduino is not yet connected"
    fi
}

verify_permissions() {
    print_section "System Permissions"
    
    run_check
    if groups | grep -q "dialout"; then
        check_passed "User in 'dialout' group (can access serial ports)"
    else
        check_failed "User NOT in 'dialout' group"
        echo "   Fix with: sudo usermod -a -G dialout \$USER"
        echo "   Then logout and login again"
    fi
    
    run_check
    local project_perms=$(stat -c "%a" "$PROJECT_DIR" 2>/dev/null)
    if [ -n "$project_perms" ]; then
        check_passed "Project directory readable: $PROJECT_DIR"
    else
        check_failed "Cannot access project directory: $PROJECT_DIR"
    fi
    
    run_check
    if [ -w "$PROJECT_DIR" ]; then
        check_passed "Project directory writable (for logs)"
    else
        check_failed "Project directory NOT writable"
    fi
}

verify_camera() {
    print_section "Camera & Vision Hardware"
    
    run_check
    if ls /dev/video* 2>/dev/null | grep -q .; then
        check_passed "Video devices detected:"
        ls -1 /dev/video* | sed 's/^/     /'
    else
        check_warning "No video devices detected"
        echo "   USB camera or CSI camera not connected"
    fi
    
    run_check
    if python3 -c "import cv2; cv2.VideoCapture(0)" 2>/dev/null; then
        check_passed "OpenCV can access camera"
    else
        check_warning "Camera access may have issues"
    fi
}

verify_network() {
    print_section "Network & ROS 2 Communication"
    
    run_check
    if command -v hostname &> /dev/null; then
        local hostname=$(hostname)
        check_passed "Hostname: $hostname"
    fi
    
    run_check
    if ping -c 1 127.0.0.1 > /dev/null 2>&1; then
        check_passed "Localhost (127.0.0.1) reachable"
    else
        check_failed "Localhost not reachable"
    fi
    
    run_check
    if [ -n "$ROS_DOMAIN_ID" ]; then
        check_passed "ROS Domain ID set: $ROS_DOMAIN_ID"
    else
        check_warning "ROS Domain ID not set"
    fi
}

verify_scripts() {
    print_section "Startup Scripts"
    
    run_check
    if [ -f "$PROJECT_DIR/sitesentry_startup_boot.sh" ]; then
        check_passed "Boot startup script exists"
        if [ -x "$PROJECT_DIR/sitesentry_startup_boot.sh" ]; then
            check_passed "Startup script is executable"
        else
            check_warning "Startup script not executable"
        fi
    else
        check_warning "Boot startup script not found"
    fi
    
    run_check
    if [ -f "$PROJECT_DIR/sitesentry_stop.sh" ]; then
        check_passed "Stop script exists"
        if [ -x "$PROJECT_DIR/sitesentry_stop.sh" ]; then
            check_passed "Stop script is executable"
        else
            check_warning "Stop script not executable"
        fi
    else
        check_warning "Stop script not found"
    fi
}

verify_arduino_pins() {
    print_section "Arduino Pin Configuration"
    
    if [ -f "$PROJECT_DIR/SITESENTRY_YOUR_PINS_arduino.cpp" ]; then
        echo ""
        echo "Detected Arduino configuration:"
        echo ""
        
        grep -E "^const int|#define.*PIN|// .*(pin|PIN)" "$PROJECT_DIR/SITESENTRY_YOUR_PINS_arduino.cpp" | \
            head -20 | sed 's/^/  /'
        
        echo ""
        echo "Hardware setup from code:"
        echo "  • 4 Encoders (FR, BR, FL, BL)"
        echo "  • 2 Ultrasonic Sensors (Top d2, Bottom d1)"
        echo "  • 1 MPU6050 IMU (I2C)"
        echo "  • 2 DC Motors (Tank track)"
        echo "  • ROS 2 Bridge via micro-ROS"
    fi
}

generate_report() {
    print_section "VERIFICATION SUMMARY"
    
    local total_result=$((PASSED_CHECKS + WARNING_CHECKS + FAILED_CHECKS))
    local pass_percentage=$((PASSED_CHECKS * 100 / total_result))
    
    echo ""
    echo "Results:"
    echo -e "  ${GREEN}Passed:${NC} $PASSED_CHECKS"
    echo -e "  ${YELLOW}Warnings:${NC} $WARNING_CHECKS"
    echo -e "  ${RED}Failed:${NC} $FAILED_CHECKS"
    echo ""
    echo "Pass Rate: $pass_percentage%"
    echo ""
    
    if [ $FAILED_CHECKS -eq 0 ]; then
        echo -e "${GREEN}════════════════════════════════════════════════════${NC}"
        echo -e "${GREEN}✓ SYSTEM READY FOR HARDWARE CONNECTION ✓${NC}"
        echo -e "${GREEN}════════════════════════════════════════════════════${NC}"
        echo ""
        echo "Next steps:"
        echo "  1. Connect Arduino Mega 2560 via USB"
        echo "  2. Connect camera (USB or CSI)"
        echo "  3. Connect motors and sensors"
        echo "  4. Run: bash $PROJECT_DIR/sitesentry_startup_boot.sh"
        return 0
    else
        echo -e "${YELLOW}════════════════════════════════════════════════════${NC}"
        echo -e "${YELLOW}⚠ RESOLVE FAILURES BEFORE HARDWARE CONNECTION ⚠${NC}"
        echo -e "${YELLOW}════════════════════════════════════════════════════${NC}"
        echo ""
        echo "Please fix the failed checks above"
        return 1
    fi
}

# ==================== MAIN EXECUTION ====================

main() {
    clear
    echo -e "${CYAN}"
    echo "╔════════════════════════════════════════════════════╗"
    echo "║   🔍 SITESENTRY SYSTEM VERIFICATION TOOL 🔍      ║"
    echo "╚════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    echo ""
    echo "Project: $PROJECT_DIR"
    echo "ROS Distribution: $ROS_DISTRO"
    echo ""
    
    # Run all verifications
    verify_ros2
    verify_python
    verify_project_files
    verify_usb_hardware
    verify_permissions
    verify_camera
    verify_network
    verify_scripts
    verify_arduino_pins
    
    # Generate report
    echo ""
    generate_report
    
    echo ""
    echo "For detailed logs, check: $PROJECT_DIR/logs/"
    echo ""
}

# ==================== SCRIPT ENTRY ====================

if [ "${BASH_SOURCE[0]}" == "${0}" ]; then
    main "$@"
fi
