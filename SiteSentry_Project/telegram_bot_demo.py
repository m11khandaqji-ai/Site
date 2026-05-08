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
