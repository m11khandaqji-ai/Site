#!/usr/bin/env python3
import rclpy
from rclpy.node import Node
from std_msgs.msg import String, Int32, Float32
from sensor_msgs.msg import Range
import requests
import os
import json
from datetime import datetime

# Telegram Bot Configuration
TOKEN = "8287352191:AAEax7cHSI_rMA2poLYac-pt1uzraLHSq68"
CHAT_ID = "5887708500"

class TelegramBotNode(Node):
    def __init__(self):
        super().__init__('telegram_bot')
        
        # Statistics tracking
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
        
        # Subscribe to sensor and detection topics
        self.alert_sub = self.create_subscription(
            String,
            '/site_alerts',
            self.alert_callback,
            10)
        
        self.left_dist_sub = self.create_subscription(
            Range,
            '/sensor/distance_left',
            self.left_distance_callback,
            10)
        
        self.right_dist_sub = self.create_subscription(
            Range,
            '/sensor/distance_right',
            self.right_distance_callback,
            10)
        
        self.left_enc_sub = self.create_subscription(
            Int32,
            '/encoder/left_ticks',
            self.left_encoder_callback,
            10)
        
        self.right_enc_sub = self.create_subscription(
            Int32,
            '/encoder/right_ticks',
            self.right_encoder_callback,
            10)
        
        # Timer for periodic status updates
        self.timer = self.create_timer(300.0, self.send_status_report)  # Every 5 minutes
        
        self.get_logger().info('🤖 SiteSentry Telegram Bot Initialized')
        self.send_telegram_msg(
            "🤖 <b>SiteSentry System Online</b>\n\n"
            "✅ Telegram monitoring activated\n"
            "📹 Vision system ready\n"
            "🎯 YOLO detector active\n"
            "📊 Sensors monitoring...\n\n"
            "🔔 Ready to receive alerts"
        )

    def alert_callback(self, msg):
        """Process detection alerts"""
        self.stats['total_alerts'] += 1
        self.stats['detections_count'] += 1
        self.stats['last_alert_time'] = datetime.now()
        
        alert_data = self._parse_alert(msg.data)
        formatted_alert = self._format_alert_message(alert_data)
        
        self.get_logger().warn(f'🚨 Detection Alert #{self.stats["total_alerts"]}: {msg.data}')
        self.send_telegram_msg(formatted_alert)
        
        # Send detection image if available
        if os.path.exists("latest_alert.jpg"):
            caption = f"🎯 <b>Detection #{self.stats['total_alerts']}</b>\n{alert_data.get('label', 'Unknown')}"
            self.send_telegram_photo("latest_alert.jpg", caption)

    def left_distance_callback(self, msg):
        """Update left distance sensor"""
        self.stats['left_distance'] = msg.range

    def right_distance_callback(self, msg):
        """Update right distance sensor"""
        self.stats['right_distance'] = msg.range

    def left_encoder_callback(self, msg):
        """Update left encoder ticks"""
        self.stats['left_encoder'] = msg.data

    def right_encoder_callback(self, msg):
        """Update right encoder ticks"""
        self.stats['right_encoder'] = msg.data

    def send_status_report(self):
        """Send periodic system status report"""
        status_message = (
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
        self.send_telegram_msg(status_message)

    def _parse_alert(self, alert_string):
        """Parse alert message to extract details"""
        try:
            return json.loads(alert_string)
        except:
            return {'label': alert_string, 'confidence': 0.0}

    def _format_alert_message(self, alert_data):
        """Format alert message with HTML styling"""
        timestamp = datetime.now().strftime('%H:%M:%S')
        label = alert_data.get('label', 'Unknown Object')
        confidence = alert_data.get('confidence', 0.0)
        
        message = (
            f"🚨 <b>DETECTION ALERT</b>\n"
            f"⏰ {timestamp}\n"
            f"Alert #{self.stats['total_alerts']}\n\n"
            f"🎯 <b>Object Detected</b>\n"
            f"  • Class: <code>{label}</code>\n"
            f"  • Confidence: <code>{confidence*100:.1f}%</code>\n\n"
            f"📡 <b>Sensor Status</b>\n"
            f"  • Left: <code>{self.stats['left_distance']:.2f}m</code>\n"
            f"  • Right: <code>{self.stats['right_distance']:.2f}m</code>\n\n"
            f"📊 <b>Stats</b>\n"
            f"  • Total Detections: <code>{self.stats['detections_count']}</code>"
        )
        return message

    def send_telegram_msg(self, text):
        """Send formatted message to Telegram"""
        url = f"https://api.telegram.org/bot{TOKEN}/sendMessage"
        payload = {
            "chat_id": CHAT_ID,
            "text": text,
            "parse_mode": "HTML"
        }
        try:
            response = requests.post(url, json=payload, timeout=10)
            if response.status_code != 200:
                self.get_logger().error(f'Telegram API error: {response.text}')
        except Exception as e:
            self.get_logger().error(f'❌ Failed to send message: {e}')

    def send_telegram_photo(self, photo_path, caption=""):
        """Send photo with caption to Telegram"""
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
                if response.status_code != 200:
                    self.get_logger().error(f'Telegram API error: {response.text}')
        except FileNotFoundError:
            self.get_logger().warn(f'⚠️ Photo not found: {photo_path}')
        except Exception as e:
            self.get_logger().error(f'❌ Failed to send photo: {e}')

def main(args=None):
    rclpy.init(args=args)
    node = TelegramBotNode()
    try:
        rclpy.spin(node)
    except KeyboardInterrupt:
        node.get_logger().info('🛑 Telegram Bot shutting down...')
    finally:
        node.destroy_node()
        rclpy.shutdown()

if __name__ == '__main__':
    main()