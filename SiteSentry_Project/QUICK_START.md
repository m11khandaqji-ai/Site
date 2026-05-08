# 🚀 Quick Start Guide - SiteSentry System

## ⚡ Start System NOW (30 seconds)

### Option 1: Automatic (Recommended)
```bash
cd /home/fablab5/Desktop/SiteSentry_Project
bash START_SYSTEM.sh
```

Then select one of:
- **1** = Full system (everything)
- **2** = Web dashboard only
- **3** = Telegram bot only
- **4** = Demo mode (no ROS needed)

---

## 📊 What You Get

### Option 1️⃣: Full System
```
Web Dashboard  → http://localhost:8080/web_dashboard.html
Telegram Bot   → Monitoring in background
ROS 2 Nodes    → Vision, SLAM, Navigation
```

### Option 2️⃣: Web Dashboard Only
```
Access: http://localhost:8080/web_dashboard.html
Features:
  ✓ Steering wheel control
  ✓ Speed display
  ✓ Sensor monitoring
  ✓ Vehicle diagnostics
  ✓ Event log
```

### Option 3️⃣: Telegram Bot Only
```
Sends alerts to: Telegram (@5887708500)
Features:
  ✓ Real-time detections
  ✓ Sensor data
  ✓ Status reports (every 5 min)
  ✓ Detection images
```

### Option 4️⃣: Demo Mode
```
Simulates:
  ✓ Detection alerts
  ✓ Sensor updates
  ✓ Status reports
  ✓ No ROS 2 required
```

---

## 🎮 Web Dashboard Controls

### Steering Wheel
- **Drag left/right** to control steering
- Shows angle in degrees
- Range: -45° to +45°

### Speed Control
- **Forward slider**: Accelerate forward
- **Reverse slider**: Go in reverse
- Shows speed in m/s
- Max: 0.3 m/s

### Buttons
- **Auto Mode**: Autonomous inspection
- **Brake**: Stop immediately
- **E-Stop**: Emergency stop

### Real-time Data
- **Sensor Data**: Distance readings
- **Status**: Battery, mode, uptime
- **Performance**: CPU, memory, FPS
- **Diagnostics**: Throttle, steering, stability
- **Event Log**: System events

---

## 💬 Telegram Bot Features

### Automatic Messages

**On Startup:**
```
🤖 SiteSentry System Online
✅ Telegram monitoring activated
📹 Vision system ready
🎯 YOLO detector active
📊 Sensors monitoring...
🔔 Ready to receive alerts
```

**On Detection:**
```
🚨 DETECTION ALERT
⏰ 14:35:22
Alert #1

🎯 Object Detected
  • Class: person
  • Confidence: 95.3%

📡 Sensor Status
  • Left: 1.25m
  • Right: 1.30m

📊 Stats
  • Total Detections: 1
```
+ Auto-sends detection image

**Every 5 Minutes:**
```
📊 SiteSentry Status Report
⏰ 2026-05-02 14:35:22

🎯 Detection Statistics
  • Total Alerts: 5
  • Detections: 5
  • Last Alert: 14:35:22

📡 Sensor Data
  • Left Distance: 1.25m
  • Right Distance: 1.30m
  • Left Encoder: 2450 ticks
  • Right Encoder: 2445 ticks

⚡ System Health
  • Battery: 85%
  • CPU Load: 25.3%
  • Memory: 245MB
```

---

## 🔧 Manual Start (If Script Doesn't Work)

### Start Web Dashboard
```bash
cd /home/fablab5/Desktop/SiteSentry_Project
python3 -m http.server 8080
# Then open: http://localhost:8080/web_dashboard.html
```

### Start Telegram Bot
```bash
cd /home/fablab5/Desktop/SiteSentry_Project
source /opt/ros/humble/setup.bash
python3 telegram_bot.py
```

---

## ✅ Verification

### Check Python Packages
```bash
python3 -c "import requests; print('✓ requests OK')"
python3 -c "import rclpy; print('✓ rclpy OK')"
```

### Check Project Files
```bash
ls -lh web_dashboard.html telegram_bot.py
```

### Check ROS 2
```bash
ros2 --version
```

---

## 🧪 Test Commands

### Test Detection Alert (in separate terminal)
```bash
source /opt/ros/humble/setup.bash
ros2 topic pub /site_alerts std_msgs/msg/String 'data: "{\"label\": \"hard_hat\", \"confidence\": 0.92}"'
```

### Test Sensor Data
```bash
ros2 topic pub /encoder/left_ticks std_msgs/msg/Int32 'data: 1234'
ros2 topic pub /encoder/right_ticks std_msgs/msg/Int32 'data: 1230'
```

---

## 🚨 Troubleshooting

### Dashboard Won't Open
```bash
# Check if server is running
lsof -i :8080

# Kill if stuck and restart
pkill -f "http.server"
python3 -m http.server 8080
```

### Telegram Bot Won't Start
```bash
# Check dependencies
pip install requests rclpy

# Test connection
python3 -c "import requests; requests.get('https://api.telegram.org')"
```

### ROS 2 Not Found
```bash
# Source ROS 2
source /opt/ros/humble/setup.bash

# Or use demo mode (no ROS needed)
bash START_SYSTEM.sh
# Select option 4
```

---

## 📋 System Architecture

```
┌─────────────────────────────────────┐
│   SiteSentry Robot System           │
├─────────────────────────────────────┤
│                                     │
│  ┌──────────────────────────────┐  │
│  │  Web Dashboard               │  │
│  │  (http://localhost:8080)     │  │
│  │  - Steering Control          │  │
│  │  - Speed Display             │  │
│  │  - Sensor Monitoring         │  │
│  └──────────────────────────────┘  │
│                                     │
│  ┌──────────────────────────────┐  │
│  │  Telegram Bot                │  │
│  │  (Real-time Alerts)          │  │
│  │  - Detections                │  │
│  │  - Status Reports            │  │
│  │  - Sensor Data               │  │
│  └──────────────────────────────┘  │
│                                     │
│  ┌──────────────────────────────┐  │
│  │  ROS 2 System                │  │
│  │  - Vision Node               │  │
│  │  - SLAM Node                 │  │
│  │  - Micro-ROS Agent           │  │
│  └──────────────────────────────┘  │
│                                     │
│  ┌──────────────────────────────┐  │
│  │  Hardware                    │  │
│  │  - Arduino (motors/sensors)  │  │
│  │  - Camera (YOLO)             │  │
│  │  - LiDAR (SLAM)              │  │
│  └──────────────────────────────┘  │
│                                     │
└─────────────────────────────────────┘
```

---

## 🎯 Next Steps

1. **Run the startup script**: `bash START_SYSTEM.sh`
2. **Choose an option** (1-4)
3. **Open web dashboard** (if selected): http://localhost:8080/web_dashboard.html
4. **Check Telegram** for bot messages
5. **Test controls** and monitor sensors

---

## 📞 Support

If something doesn't work:
1. Check the troubleshooting section above
2. Verify all files exist in `/home/fablab5/Desktop/SiteSentry_Project`
3. Ensure Python 3 and dependencies are installed
4. Check ROS 2 is properly sourced

**All set! Ready to go! 🚀**
