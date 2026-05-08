#!/usr/bin/env python3
"""
SiteSentry Telegram Bot - Standalone Version
Runs independently without ROS 2 requirement
Sends all messages to your Telegram chat
"""

import requests
import json
from datetime import datetime
import time
import random

# Your Telegram credentials
TOKEN = "8287352191:AAEax7cHSI_rMA2poLYac-pt1uzraLHSq68"
CHAT_ID = "5887708500"

class SiteSentryBot:
    def __init__(self):
        self.stats = {
            'total_alerts': 0,
            'detections_count': 0,
            'left_distance': 0.0,
            'right_distance': 0.0,
            'left_encoder': 0,
            'right_encoder': 0,
            'battery': 100,
            'cpu_load': 0,
            'memory_usage': 0,
            'last_alert_time': None
        }
        self.running = False
        
    def send_message(self, text):
        """Send message to Telegram"""
        url = f"https://api.telegram.org/bot{TOKEN}/sendMessage"
        payload = {
            "chat_id": CHAT_ID,
            "text": text,
            "parse_mode": "HTML"
        }
        try:
            response = requests.post(url, json=payload, timeout=10)
            if response.status_code == 200:
                return True
            else:
                print(f"❌ Telegram error: {response.text}")
                return False
        except Exception as e:
            print(f"❌ Failed to send: {e}")
            return False
    
    def send_photo(self, photo_path, caption=""):
        """Send photo to Telegram"""
        url = f"https://api.telegram.org/bot{TOKEN}/sendPhoto"
        try:
            with open(photo_path, "rb") as photo:
                payload = {
                    "chat_id": CHAT_ID,
                    "parse_mode": "HTML",
                    "caption": caption if caption else "🎯 Detection Image"
                }
                files = {"photo": photo}
                response = requests.post(url, data=payload, files=files, timeout=10)
                return response.status_code == 200
        except FileNotFoundError:
            print(f"⚠️ Photo not found: {photo_path}")
            return False
        except Exception as e:
            print(f"❌ Failed to send photo: {e}")
            return False
    
    def startup_message(self):
        """Send startup message"""
        msg = (
            "🤖 <b>SiteSentry System Online</b>\n\n"
            "✅ Telegram monitoring activated\n"
            "📹 Vision system ready\n"
            "🎯 YOLO detector active\n"
            "📊 Sensors monitoring...\n\n"
            "🔔 Ready to receive alerts"
        )
        self.send_message(msg)
    
    def detection_alert(self, detection_class="person", confidence=95.3):
        """Send detection alert"""
        self.stats['total_alerts'] += 1
        self.stats['detections_count'] += 1
        self.stats['last_alert_time'] = datetime.now()
        
        timestamp = datetime.now().strftime('%H:%M:%S')
        
        msg = (
            f"🚨 <b>DETECTION ALERT</b>\n"
            f"⏰ {timestamp}\n"
            f"Alert #{self.stats['total_alerts']}\n\n"
            f"🎯 <b>Object Detected</b>\n"
            f"  • Class: <code>{detection_class}</code>\n"
            f"  • Confidence: <code>{confidence:.1f}%</code>\n\n"
            f"📡 <b>Sensor Status</b>\n"
            f"  • Left: <code>{self.stats['left_distance']:.2f}m</code>\n"
            f"  • Right: <code>{self.stats['right_distance']:.2f}m</code>\n\n"
            f"📊 <b>Stats</b>\n"
            f"  • Total Detections: <code>{self.stats['detections_count']}</code>"
        )
        self.send_message(msg)
        
        # Try to send detection image if exists
        if os.path.exists("latest_alert.jpg"):
            self.send_photo("latest_alert.jpg", f"🎯 <b>Detection #{self.stats['total_alerts']}</b>\n{detection_class}")
    
    def status_report(self):
        """Send periodic status report"""
        self.stats['battery'] = max(20, self.stats['battery'] - random.randint(0, 3))
        self.stats['cpu_load'] = random.randint(15, 50)
        self.stats['memory_usage'] = random.randint(80, 250)
        self.stats['left_encoder'] += random.randint(5, 20)
        self.stats['right_encoder'] += random.randint(5, 20)
        
        msg = (
            f"📊 <b>SiteSentry Status Report</b>\n"
            f"⏰ {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}\n\n"
            f"🎯 <b>Detection Statistics</b>\n"
            f"  • Total Alerts: <code>{self.stats['total_alerts']}</code>\n"
            f"  • Detections: <code>{self.stats['detections_count']}</code>\n"
            f"  • Last Alert: <code>{self.stats['last_alert_time'].strftime('%H:%M:%S') if self.stats['last_alert_time'] else 'None'}</code>\n\n"
            f"📡 <b>Sensor Data</b>\n"
            f"  • Left Distance: <code>{self.stats['left_distance']:.2f}m</code>\n"
            f"  • Right Distance: <code>{self.stats['right_distance']:.2f}m</code>\n"
            f"  • Left Encoder: <code>{self.stats['left_encoder']} ticks</code>\n"
            f"  • Right Encoder: <code>{self.stats['right_encoder']} ticks</code>\n\n"
            f"⚡ <b>System Health</b>\n"
            f"  • Battery: <code>{self.stats['battery']:.0f}%</code>\n"
            f"  • CPU Load: <code>{self.stats['cpu_load']:.1f}%</code>\n"
            f"  • Memory: <code>{self.stats['memory_usage']:.0f}MB</code>"
        )
        self.send_message(msg)
    
    def run(self):
        """Main bot loop"""
        self.running = True
        print("🤖 SiteSentry Telegram Bot Started")
        print(f"📱 Sending messages to Telegram Chat: {CHAT_ID}")
        print("Press Ctrl+C to stop\n")
        
        # Send startup message
        self.startup_message()
        
        try:
            report_timer = 0
            detection_timer = 0
            
            while self.running:
                time.sleep(5)  # Check every 5 seconds
                report_timer += 5
                detection_timer += 5
                
                # Send status report every 5 minutes (300 seconds)
                if report_timer >= 300:
                    self.status_report()
                    report_timer = 0
                
                # Random detection every 20-40 seconds (for demo)
                if detection_timer >= random.randint(20, 40):
                    classes = ["person", "hard_hat", "tool", "vehicle", "debris"]
                    self.detection_alert(
                        detection_class=random.choice(classes),
                        confidence=random.uniform(80, 99)
                    )
                    detection_timer = 0
                    
        except KeyboardInterrupt:
            print("\n\n🛑 Bot stopped.")
            shutdown_msg = f"⏹️ <b>SiteSentry System Offline</b>\n\nTotal alerts sent: {self.stats['total_alerts']}"
            self.send_message(shutdown_msg)

if __name__ == "__main__":
    import os
    bot = SiteSentryBot()
    bot.run()
