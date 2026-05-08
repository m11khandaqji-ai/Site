#!/bin/bash

# 🚀 SiteSentry System Startup Script
PROJECT_DIR="/home/fablab5/Desktop/SiteSentry_Project"
cd "$PROJECT_DIR"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Status functions
print_status() { echo -e "${GREEN}[✓]${NC} $1"; }
print_error() { echo -e "${RED}[✗]${NC} $1"; }
print_info() { echo -e "${BLUE}[i]${NC} $1"; }
print_warning() { echo -e "${YELLOW}[!]${NC} $1"; }

# ========================================
# FUNCTIONS DEFINED HERE (MUST BE FIRST)
# ========================================

web_dashboard_only() {
    echo ""
    print_info "Starting Web Dashboard Server..."
    echo ""
    print_status "Web Dashboard URL: http://localhost:8080/web_dashboard.html"
    echo ""
    print_info "Dashboard features:"
    echo "  • Sensor monitoring"
    echo "  • Vehicle control with steering wheel"
    echo "  • Real-time speed display"
    echo "  • Performance metrics"
    echo "  • System event logs"
    echo ""
    print_warning "Press Ctrl+C to stop the server"
    echo ""
    python3 -m http.server 8080
}

demo_mode() {
    echo ""
    print_status "Demo Mode: Simulated System"
    echo ""
    
    # Create demo bot
    cat > telegram_bot_demo.py << 'EOF'
#!/usr/bin/env python3
import time
from datetime import datetime

print("🤖 SiteSentry Telegram Bot (DEMO MODE)")
print("=" * 50)
print("\nSimulating detection and sensor updates...\n")

print("✅ System Online")
print("📡 Sensors initialized")
print("🎯 Vision system ready\n")

stats = {'total_alerts': 0, 'detections_count': 0, 'left_distance': 1.25,
         'right_distance': 1.30, 'left_encoder': 0, 'right_encoder': 0, 'battery': 95}

def simulate_detection():
    stats['total_alerts'] += 1
    stats['detections_count'] += 1
    stats['left_encoder'] += 50
    stats['right_encoder'] += 48
    
    print(f"[{datetime.now().strftime('%H:%M:%S')}] 🚨 DETECTION ALERT #{stats['total_alerts']}")
    print(f"  Class: hard_hat")
    print(f"  Confidence: 92.5%")
    print(f"  Left Sensor: {stats['left_distance']:.2f}m")
    print(f"  Right Sensor: {stats['right_distance']:.2f}m\n")

def simulate_status():
    stats['battery'] -= 2
    if stats['battery'] < 20:
        stats['battery'] = 95
    
    print(f"[{datetime.now().strftime('%H:%M:%S')}] 📊 STATUS REPORT")
    print(f"  Total Alerts: {stats['total_alerts']}")
    print(f"  Detections: {stats['detections_count']}")
    print(f"  Battery: {stats['battery']}%")
    print(f"  Left Encoder: {stats['left_encoder']} ticks")
    print(f"  Right Encoder: {stats['right_encoder']} ticks\n")

try:
    report_count = 0
    while True:
        time.sleep(2)
        report_count += 1
        if report_count % 3 == 0:
            simulate_detection()
        if report_count % 5 == 0:
            simulate_status()
except KeyboardInterrupt:
    print("\n\n🛑 Bot stopped.")
    print(f"Total alerts sent: {stats['total_alerts']}")
EOF
    
    print_info "Running simulated bot..."
    echo ""
    python3 telegram_bot_demo.py
}

config_check() {
    echo ""
    echo "════════════════════════════════════════════════════"
    echo -e "${BLUE}System Configuration${NC}"
    echo "════════════════════════════════════════════════════"
    echo ""
    
    print_status "Python version: $(python3 --version)"
    
    echo ""
    print_info "Python Packages:"
    python3 -c "import requests; print('  ✓ requests')" 2>/dev/null || echo "  ✗ requests"
    python3 -c "import rclpy; print('  ✓ rclpy')" 2>/dev/null || echo "  ✗ rclpy"
    
    echo ""
    print_info "Project Files:"
    [ -f "web_dashboard.html" ] && echo "  ✓ web_dashboard.html" || echo "  ✗ web_dashboard.html"
    [ -f "telegram_bot.py" ] && echo "  ✓ telegram_bot.py" || echo "  ✗ telegram_bot.py"
    
    echo ""
    print_info "Server Ports:"
    echo "  • Web Dashboard: 8080"
    echo "  • ROS 2 Bridge: 9090 (websocket)"
    
    echo ""
}

setup_venv() {
    echo ""
    print_info "Setting up Python Virtual Environment..."
    echo ""
    
    VENV_DIR="$PROJECT_DIR/sitesentry_venv"
    
    if [ -d "$VENV_DIR" ]; then
        print_status "Virtual environment already exists"
        read -p "Recreate it? (y/n): " recreate
        [ "$recreate" = "y" ] && rm -rf "$VENV_DIR"
    fi
    
    print_info "Creating virtual environment..."
    python3 -m venv "$VENV_DIR"
    source "$VENV_DIR/bin/activate"
    
    print_info "Installing packages..."
    pip install --upgrade pip --quiet
    pip install requests rclpy --quiet
    
    print_status "Virtual environment ready!"
    echo ""
    echo "To activate it in the future, run:"
    echo "  source $VENV_DIR/bin/activate"
}

# ========================================
# MAIN SCRIPT
# ========================================

clear
echo -e "${BLUE}"
echo "╔════════════════════════════════════════════════════╗"
echo "║           🤖 SiteSentry Robot System 🤖           ║"
echo "║              Initialization Script                ║"
echo "╚════════════════════════════════════════════════════╝"
echo -e "${NC}"

echo ""
print_info "Checking Python installation..."
if command -v python3 &> /dev/null; then
    PYTHON_VERSION=$(python3 --version 2>&1 | awk '{print $2}')
    print_status "Python $PYTHON_VERSION found"
else
    print_error "Python 3 not found"
    exit 1
fi

echo ""
print_info "Checking dependencies..."
python3 -c "import requests" 2>/dev/null && print_status "requests found" || print_warning "requests not found"
python3 -c "import rclpy" 2>/dev/null && print_status "rclpy found" || print_warning "rclpy not found (optional)"

echo ""
print_info "Verifying project files..."
[ -f "web_dashboard.html" ] && print_status "web_dashboard.html found" || { print_error "web_dashboard.html missing"; exit 1; }
[ -f "telegram_bot.py" ] && print_status "telegram_bot.py found" || { print_error "telegram_bot.py missing"; exit 1; }

echo ""
echo "════════════════════════════════════════════════════"
echo -e "${BLUE}Select startup mode:${NC}"
echo "════════════════════════════════════════════════════"
echo ""
echo "  1) 📊 Web Dashboard Only (RECOMMENDED)"
echo "  2) 🧪 Demo Mode (No dependencies needed)"
echo "  3) 🐍 Setup Virtual Environment"
echo "  4) ⚙️  Configuration Check"
echo "  5) 🚪 Exit"
echo ""
read -p "Enter choice (1-5): " choice

case $choice in
    1) web_dashboard_only ;;
    2) demo_mode ;;
    3) setup_venv ;;
    4) config_check ;;
    5) print_status "Exiting"; exit 0 ;;
    *) print_error "Invalid choice"; exit 1 ;;
esac
