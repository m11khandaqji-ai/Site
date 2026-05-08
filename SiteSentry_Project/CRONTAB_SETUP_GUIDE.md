# 🤖 SITESENTRY - CRONTAB AUTOSTART SETUP GUIDE

## Quick Summary

The robot will **automatically start all systems when your PC boots** using crontab.

---

## Step-by-Step Setup

### Step 1: Make Scripts Executable

Open terminal and run:

```bash
cd /home/fablab5/Desktop/SiteSentry_Project
chmod +x sitesentry_startup_boot.sh
chmod +x sitesentry_stop.sh
chmod +x sitesentry_verify_system.sh
```

### Step 2: Verify System is Ready

**Before connecting any hardware**, run the verification script:

```bash
bash /home/fablab5/Desktop/SiteSentry_Project/sitesentry_verify_system.sh
```

This will check:
- ✓ ROS 2 installation
- ✓ Python dependencies
- ✓ Project files
- ✓ Permissions
- ✓ Camera setup
- ✓ Arduino configuration

**Wait for green checkmarks before proceeding!**

---

### Step 3: Configure Crontab for Auto-Boot

Edit your crontab:

```bash
sudo crontab -e
```

Or for your specific user:

```bash
crontab -e
```

**Add these lines at the end:**

```bash
# ========== SITESENTRY ROBOT AUTOSTART ==========
# Start robot system at boot (@reboot)
@reboot /home/fablab5/Desktop/SiteSentry_Project/sitesentry_startup_boot.sh

# Optional: Restart daily at 3 AM (if you want daily restart)
# 0 3 * * * /home/fablab5/Desktop/SiteSentry_Project/sitesentry_startup_boot.sh

# Optional: Log cron execution
# */5 * * * * echo "Cron is running" >> /tmp/cron_check.log
```

**Save and exit:**
- If using `nano`: Press `Ctrl+X`, then `Y`, then `Enter`
- If using `vi`: Press `Esc`, type `:wq`, then `Enter`

---

### Step 4: Verify Crontab is Set

Check your crontab:

```bash
crontab -l
```

You should see:
```
@reboot /home/fablab5/Desktop/SiteSentry_Project/sitesentry_startup_boot.sh
```

---

### Step 5: Connect Hardware

Once crontab is configured and verified, connect:

1. **Arduino Mega 2560** via USB
   - Use USB A-B cable
   - Check `/dev/ttyUSB0` or `/dev/ttyACM0`

2. **Camera** (USB or CSI)
   - CSI: Connect to camera port on mini PC
   - USB: Connect any USB camera

3. **Motors & Sensors**
   - Follow the pin configuration in `SITESENTRY_YOUR_PINS_arduino.cpp`
   - **YOUR EXACT PINS:**
     - Encoders: FR(28,22), BR(26,24), FL(50,46), BL(51,40)
     - Ultrasonic: Top(8→9), Bottom(6→7)
     - Motors: Left(31,33,12), Right(35,37,13)

---

### Step 6: Reboot and Verify

Reboot your PC:

```bash
sudo reboot
```

**After reboot, check if everything started:**

```bash
# Check running processes
ps aux | grep -E "micro_ros_agent|vision_node|dashboard_node|http.server"

# Check logs
tail -f /home/fablab5/Desktop/SiteSentry_Project/logs/sitesentry_startup_*.log

# Access web dashboard
# Open browser: http://localhost:8080/web_dashboard.html

# Check ROS 2 topics
source /opt/ros/humble/setup.bash
ros2 topic list
```

---

## Running the Startup Script Manually

If you need to restart the system manually:

```bash
# Start all components
bash /home/fablab5/Desktop/SiteSentry_Project/sitesentry_startup_boot.sh

# Stop all components
bash /home/fablab5/Desktop/SiteSentry_Project/sitesentry_stop.sh

# Verify system status
bash /home/fablab5/Desktop/SiteSentry_Project/sitesentry_verify_system.sh
```

---

## Troubleshooting

### Issue: Crontab doesn't run at boot

**Fix:**
```bash
# Restart cron service
sudo systemctl restart cron

# Check if cron is running
sudo systemctl status cron

# Check syslog for errors
tail -f /var/log/syslog | grep CRON
```

### Issue: Arduino not detected

**Fix:**
```bash
# Check USB permissions
sudo usermod -a -G dialout $USER

# Log out and log back in, then verify:
groups

# Should include "dialout"
```

### Issue: ROS 2 not found

**Fix:**
```bash
# Verify ROS 2 is installed
ls /opt/ros/

# Should show: humble (or your distro)

# If missing, install:
sudo apt update
sudo apt install ros-humble-desktop
```

### Issue: Logs show permission denied

**Fix:**
```bash
# Make sure scripts are executable
chmod +x /home/fablab5/Desktop/SiteSentry_Project/*.sh

# Check project directory permissions
ls -la /home/fablab5/Desktop/SiteSentry_Project/
```

### Issue: Camera not detected

**Fix:**
```bash
# Check video devices
ls -la /dev/video*

# If empty, camera is not connected
# Connect USB camera or enable CSI camera in settings

# Test camera
python3 -c "import cv2; cap = cv2.VideoCapture(0); print(cap.isOpened())"
```

### Issue: Micro-ROS agent won't start

**Fix:**
```bash
# Make sure Arduino is plugged in
lsusb

# Check serial port
ls /dev/tty*

# Install micro-ROS agent if missing
sudo apt install ros-humble-micro-ros-agent

# Test connection manually
micro_ros_agent serial --dev /dev/ttyACM0 -b 115200
```

---

## Monitoring in Real-Time

Once the system is running:

```bash
# Watch startup log
tail -f /home/fablab5/Desktop/SiteSentry_Project/logs/sitesentry_startup_*.log

# Watch ROS 2 topics
source /opt/ros/humble/setup.bash
ros2 topic echo /sitesentry/wall_tilt

# Watch ROS 2 nodes
ros2 node list

# Watch running processes
watch 'ps aux | grep -E "(micro_ros|vision|dashboard|http)" | grep -v grep'

# Check web dashboard
# Open: http://localhost:8080/web_dashboard.html
```

---

## Hardware Connections Verification

### Arduino Mega 2560 Pins (from code)

```
ENCODERS:
  Front Right: A=28, B=22
  Back Right:  A=26, B=24
  Front Left:  A=50, B=46
  Back Left:   A=51, B=40

ULTRASONIC SENSORS:
  Top (d2):    TRIG=8, ECHO=9
  Bottom (d1): TRIG=6, ECHO=7

MOTORS:
  Left Motor:  IN1=31, IN2=33, PWM=12
  Right Motor: IN1=35, IN2=37, PWM=13

IMU (I2C):
  SDA=20, SCL=21 (default Mega I2C)
```

---

## Safe Shutdown

**DON'T just unplug the robot!** Always do a clean shutdown:

```bash
# Stop all systems
bash /home/fablab5/Desktop/SiteSentry_Project/sitesentry_stop.sh

# Check nothing is running
ps aux | grep -E "micro_ros_agent|vision_node|dashboard_node" | grep -v grep

# Should return empty (nothing running)
```

---

## Emergency Stop

If something is stuck:

```bash
# Kill specific process
killall micro_ros_agent
killall python3  # ⚠️ Use carefully - kills all Python processes

# Or use the stop script
bash /home/fablab5/Desktop/SiteSentry_Project/sitesentry_stop.sh
```

---

## Next Steps After Setup

1. ✅ Run verification script
2. ✅ Connect Arduino
3. ✅ Configure crontab
4. ✅ Reboot
5. ✅ Verify all systems started
6. ✅ Test web dashboard
7. ✅ Run ROS 2 commands to verify nodes

---

## Support

If you encounter issues:

1. **Check logs:** `tail -f /home/fablab5/Desktop/SiteSentry_Project/logs/*`
2. **Run verification:** `bash sitesentry_verify_system.sh`
3. **Check crontab:** `crontab -l`
4. **Check processes:** `ps aux | grep sitesentry`
5. **Test manually:** `bash sitesentry_startup_boot.sh`

---

**Your robot system is now ready to run automatically on every boot!** 🤖

