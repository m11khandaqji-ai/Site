# 🚀 SiteSentry Orchestration - Quick Start Guide

## What You Have

A **fully automated robot orchestration system** that:
1. Listens for Telegram commands
2. Accepts CAD file uploads
3. Triggers **all autonomous systems simultaneously** on file receipt
4. Runs independently without manual intervention

---

## ⚡ Start the Robot in 30 Seconds

### Step 1: Start the Orchestration System

```bash
cd /home/fablab5/Desktop/SiteSentry_Project
bash startup.sh
```

**You'll see:**
```
╔════════════════════════════════════════════════════╗
║  🤖  SITESENTRY AUTONOMOUS ROBOT ORCHESTRATOR  🤖  ║
│     Master Orchestration & Automation System       │
╚════════════════════════════════════════════════════╝

[INFO] Starting FULL AUTONOMOUS OPERATION
[✓] Directories created
[✓] Dependencies checked
[✓] tmux session started
[✓] Telegram bot started
[✓] Orchestration monitor active

🟢 SYSTEM ONLINE - Awaiting Telegram Trigger
```

### Step 2: Send `/start` via Telegram

Open Telegram and send:
```
/start
```

**Bot replies:**
```
Waiting for the CAD file...
```

### Step 3: Upload CAD File

Send your site CAD file (`.dwg`, `.dxf`, `.pdf`, `.step`, `.iges`) to the bot.

**Bot automatically replies:**
```
✅ CAD File Received Successfully
site_plan.dwg
Size: 2.45 MB

🚀 Starting Autonomous Operation...

The robot is now:
📍 Mapping the environment (LiDAR SLAM)
👁️  Detecting objects (YOLO Vision)
⚙️  Controlling motors (Arduino)
📊 Monitoring sensors

Real-time alerts will be sent as detections occur.
```

### ✅ Your robot is now FULLY AUTONOMOUS

Everything happens automatically:
- 📍 **LiDAR** scans and maps environment
- 👁️ **YOLO** detects objects in real-time
- ⚙️ **Arduino** controls motors and sensors
- 📡 **ROS 2** orchestrates all communication

---

## 📊 Monitor Your Robot

### View All Processes

In the terminal where you started `startup.sh`:

```bash
# The tmux session shows all 6 windows:
# - master: Control center
# - telegram: Bot listener
# - vision: YOLO detection
# - controller: Arduino control
# - slam: LiDAR mapping
# - monitor: Orchestration
# - logs: Live logs
```

Switch between windows:
```
Ctrl+B, N    (next window)
Ctrl+B, P    (previous window)
Ctrl+B, 0-6  (jump to specific window)
```

### Check Status

In a new terminal:
```bash
bash startup.sh --status
```

**Shows:**
```json
{
  "status": "AUTONOMOUS_RUNNING",
  "timestamp": "2026-05-08T19:30:45",
  "components": {
    "vision_system": "ACTIVE (PID: 12345)",
    "motor_control": "ACTIVE (PID: 12346)",
    "slam_mapping": "ACTIVE (PID: 12347)"
  }
}
```

### View Live Logs

```bash
tail -f /home/fablab5/Desktop/SiteSentry_Project/logs/orchestration.log
tail -f /home/fablab5/Desktop/SiteSentry_Project/logs/telegram_bot.log
```

---

## 🛑 Stop the Robot

### Option 1: Via Telegram (Graceful)

Send:
```
/stop
```

Bot replies:
```
🛑 Robot Mission Stopped

All autonomous operations halted.
```

### Option 2: In Terminal (Graceful)

```bash
bash startup.sh --stop
```

### Option 3: Emergency Stop

Press in terminal:
```
Ctrl+C
```

All processes immediately terminate safely.

---

## 📋 System Components

Each component runs independently in a tmux window:

| Component | Purpose | Status |
|-----------|---------|--------|
| **Telegram Bot** | User interface, CAD file handler | Always running |
| **Orchestration Monitor** | Detects triggers, starts systems | Always running |
| **Vision (YOLO)** | Object detection, hazard identification | Triggered on CAD file |
| **Motor Control** | Arduino commands, movement | Triggered on CAD file |
| **SLAM/LiDAR** | Mapping, navigation | Triggered on CAD file |

---

## 🔧 Advanced Usage

### Demo Mode (No Hardware Required)

```bash
bash startup.sh --demo
```

Simulates all systems without hardware connection.

### View Real-Time Activity

```bash
# Option 1: From within tmux
Ctrl+B, N  (switch to different windows)

# Option 2: Watch logs in new terminal
tail -f logs/orchestration_monitor.log
```

### Manual Trigger (Testing)

```bash
# Manually trigger autonomous systems
echo "START_AUTONOMOUS" > .orchestration_signal

# Or stop them
echo "STOP" > .orchestration_signal
```

---

## 🐛 Troubleshooting

### Bot Not Responding

```bash
# Check if bot is running in tmux
tmux list-windows -t sitesentry_robot
# Should show: telegram (running)

# Check bot logs
tail -f logs/telegram_bot.log

# Verify bot token configuration
grep TOKEN telegram_bot_orchestrator.py
```

### CAD File Not Triggering Robots

```bash
# Check monitor logs
tail -f logs/orchestration_monitor.log

# Verify CAD file was downloaded
ls -la cad_files/

# Check orchestration signal file
cat .orchestration_signal

# Manually trigger (for testing)
echo "START_AUTONOMOUS" > .orchestration_signal
```

### Robot Systems Not Starting

```bash
# Check individual component logs
tail -f logs/vision_node.log
tail -f logs/motor_control.log
tail -f logs/slam_system.log

# Verify Python dependencies
python3 -c "import cv2, ultralytics, rclpy; print('✓ OK')"

# Check ROS 2 in Docker
docker exec ros2_robot bash -c "ros2 --version"
```

### tmux Session Issues

```bash
# Kill existing session
tmux kill-session -t sitesentry_robot

# Check all sessions
tmux list-sessions

# Create new session manually
tmux new-session -d -s sitesentry_robot
```

---

## 📁 Key Files Location

```
/home/fablab5/Desktop/SiteSentry_Project/

MAIN SCRIPTS:
├── startup.sh                      ← Run this to start
├── monitor_orchestration.sh        ← Trigger monitor
├── telegram_bot_orchestrator.py    ← Bot + CAD handler

ROBOT SYSTEMS:
├── vision_node.py                  ← YOLO detection
├── sitesentry_controller.py        ← Arduino control
├── SITESENTRY_ros2_launch.py       ← LiDAR SLAM

CONFIGURATION:
├── .robot_status                   ← Current state (JSON)
├── .orchestration_signal           ← Trigger file
├── cad_files/                      ← Uploaded CAD files

LOGS:
└── logs/
    ├── orchestration.log           ← Main orchestration
    ├── orchestration_monitor.log   ← Trigger events
    ├── telegram_bot.log            ← Bot activity
    ├── vision_node.log             ← YOLO output
    ├── motor_control.log           ← Motor events
    └── slam_system.log             ← LiDAR output
```

---

## 🎮 Telegram Bot Commands

```
/start      → Initialize and wait for CAD file
/stop       → Stop all autonomous operations
/status     → Show current robot status
/help       → Display this help message
```

---

## 📊 System Architecture Summary

```
User (Telegram)
    ↓ /start + CAD file
Telegram Bot
    ↓ CAD file received
Orchestration Monitor
    ↓ START_AUTONOMOUS signal
    ├→ Vision System (YOLO)
    ├→ Motor Control (Arduino)
    └→ SLAM/Mapping (LiDAR)
         ↓
    ROS 2 Message Bus
         ↓
    Concurrent Autonomous Operation
```

**Key Point:** All three systems (vision, motor, SLAM) start **simultaneously** - true parallel execution, not sequential.

---

## 🔐 Security Notes

⚠️ **Important:**
- Keep Telegram bot TOKEN secret
- Never share `.robot_status` file publicly
- Restrict CAD file permissions
- Use strong passwords for Telegram account
- Keep logs private (may contain sensitive data)

---

## 📞 Quick Reference Commands

```bash
# Start
bash startup.sh

# Check status
bash startup.sh --status

# Stop
bash startup.sh --stop

# Demo mode
bash startup.sh --demo

# Attach to tmux
tmux attach -t sitesentry_robot

# View logs
tail -f logs/orchestration.log

# List all components
tmux list-windows -t sitesentry_robot

# Kill session (emergency)
tmux kill-session -t sitesentry_robot
```

---

## 🎯 Expected Behavior Timeline

```
T=0 seconds     → Run: bash startup.sh
T=2 seconds     → All processes initialized
T=3-5 seconds   → Wait for /start command

T=5+ seconds    → User sends /start
T=6+ seconds    → Bot: "Waiting for the CAD file..."

T=10+ seconds   → User uploads CAD file
T=11 seconds    → Bot downloads and validates
T=12 seconds    → Bot: "Starting Autonomous Operation..."

T=13 seconds    → START_AUTONOMOUS signal written
T=14 seconds    → Monitor detects signal
T=15 seconds    → YOLO initializes
T=15 seconds    → Arduino connects
T=15 seconds    → LiDAR starts scanning

T=16+ seconds   → FULLY AUTONOMOUS
                   - Robot detecting
                   - Robot moving
                   - Robot mapping
```

---

## 🚀 You're Ready!

Your SiteSentry robot is now configured for **complete autonomous operation**. Simply:

1. **Run:** `bash startup.sh`
2. **Send:** `/start` in Telegram
3. **Upload:** Your CAD file
4. **Watch:** Your robot work independently

Everything else is **automatic**! 🤖

---

**Questions?** Check `ORCHESTRATION_ARCHITECTURE.md` for detailed technical documentation.
