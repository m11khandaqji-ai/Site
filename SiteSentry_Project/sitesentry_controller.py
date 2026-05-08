#!/usr/bin/env python3
import rclpy
from rclpy.node import Node
from std_msgs.msg import String
import serial
import time
import re
import json
import threading

class SiteSentryController(Node):
    def __init__(self):
        super().__init__('sitesentry_controller')
        self.get_logger().info("SiteSentry Controller Node Initializing...")

        # --- Serial Port Configuration ---
        try:
            self.arduino_serial = serial.Serial('/dev/ttyACM0', 9600, timeout=2)
            self.get_logger().info("Successfully connected to Arduino on /dev/ttyACM0.")
        except serial.SerialException as e:
            self.get_logger().error(f"Failed to connect to Arduino: {e}")
            self.get_logger().error("Please check the port and permissions (e.g., 'sudo usermod -a -G dialout $USER').")
            rclpy.shutdown()
            return

        # --- ROS 2 Publishers & Subscribers ---
        self.status_publisher = self.create_publisher(String, 'sitesentry/status', 10)
        self.report_publisher = self.create_publisher(String, 'sitesentry/report', 10)
        self.create_subscription(String, 'sitesentry/cad_plan', self.cad_plan_callback, 10)
        self.create_subscription(String, 'sitesentry/navigation_command', self.navigation_callback, 10)

        # --- Regex for Parsing Arduino Data ---
        self.tilt_pattern = re.compile(r"TILT:([\d.-]+)\|TOP:(\d+)mm\|BOT:(\d+)mm")

        self.get_logger().info("SiteSentry Controller is ready and waiting for a CAD plan.")

    def navigation_callback(self, msg):
        """Receives simple navigation commands ('w', 'a', 's', 'd', 'x')."""
        command = msg.data.lower()
        if command in ['w', 's', 'a', 'd', 'x']:
            self.send_serial_command(command)
            self.get_logger().info(f"Sent navigation command: {command}")
        else:
            self.get_logger().warning(f"Received invalid navigation command: {command}")

    def send_serial_command(self, command):
        """Sends a single character command to the Arduino."""
        try:
            self.arduino_serial.write(command.encode('utf-8'))
        except serial.SerialException as e:
            self.get_logger().error(f"Error writing to serial port: {e}")

    def request_measurement(self):
        """Sends 'r' to request a measurement and parses the response."""
        self.get_logger().info("Requesting measurement from Arduino...")
        self.send_serial_command('r')
        
        # Wait for the specific TILT data, ignoring debug messages
        while rclpy.ok():
            try:
                line = self.arduino_serial.readline().decode('utf-8').strip()
                if not line:
                    continue # Timeout occurred
                
                if line.startswith("encErr:"):
                    self.get_logger().debug(f"Ignoring debug line: {line}")
                    continue

                match = self.tilt_pattern.match(line)
                if match:
                    tilt = float(match.group(1))
                    top_dist = int(match.group(2))
                    bot_dist = int(match.group(3))
                    self.get_logger().info(f"Successfully parsed measurement: Tilt={tilt}, Top={top_dist}mm, Bot={bot_dist}mm")
                    return {"tilt": tilt, "top_distance": top_dist, "bottom_distance": bot_dist}
                else:
                    self.get_logger().warning(f"Received unexpected serial data: {line}")

            except serial.SerialException as e:
                self.get_logger().error(f"Serial read error: {e}")
                return None
            except UnicodeDecodeError:
                self.get_logger().warning("Unicode decode error on serial line. Ignoring.")
                continue
        return None

    def cad_plan_callback(self, msg):
        """Callback to execute a full audit plan from a JSON string."""
        self.get_logger().info("Received new CAD plan. Starting audit...")
        self.publish_status("Audit started.")
        
        try:
            plan = json.loads(msg.data)
            audit_points = plan.get('audit_points', [])
            self.get_logger().info(f"Plan contains {len(audit_points)} audit points.")
        except json.JSONDecodeError:
            self.get_logger().error("Failed to parse CAD plan JSON.")
            self.publish_status("Error: Invalid CAD plan format.")
            return

        final_report = {
            "wall_tilt_results": [],
            "socket_detections": [], # Placeholder
            "lidar_map_path": "/path/to/final_map.pgm" # Placeholder
        }

        for i, point in enumerate(audit_points):
            point_id = point.get('id', 'N/A')
            coords = point.get('coordinates', {})
            self.get_logger().info(f"--- Processing Point {i+1}/{len(audit_points)} (ID: {point_id}) ---")
            
            # 1. Navigate to coordinates (simulation)
            self.get_logger().info(f"Navigating to {coords}. (Simulation - sending 'w' then 'x')")
            self.publish_status(f"Navigating to point {point_id}...")
            self.send_serial_command('w') # Simulate moving
            time.sleep(2) # Simulate travel time
            self.send_serial_command('x') # Stop at destination
            self.get_logger().info("Arrived at destination.")
            self.publish_status(f"Arrived at point {point_id}. Taking measurement.")

            # 2. Request measurement
            measurement = self.request_measurement()
            
            if measurement:
                measurement['point_id'] = point_id
                final_report["wall_tilt_results"].append(measurement)
                
                # 3. Push data to dashboard and Telegram (via ROS topics)
                report_str = json.dumps(measurement)
                self.report_publisher.publish(String(data=report_str))
                self.publish_status(f"Measurement for point {point_id} complete: Tilt {measurement['tilt']}°")
            else:
                self.get_logger().error(f"Failed to get measurement for point {point_id}.")
                self.publish_status(f"Error: Failed measurement at point {point_id}.")

        # 4. Final report generation
        self.get_logger().info("All audit points processed. Generating final report.")
        # In a real system, you would trigger the vision node to get socket detections
        # and the mapping node to save the final map.
        final_report_str = json.dumps(final_report)
        self.report_publisher.publish(String(data=final_report_str)) # Publish final report
        self.publish_status("Audit complete. Final report generated.")
        self.get_logger().info("--- AUDIT COMPLETE ---")

    def publish_status(self, message):
        """Publishes a status message."""
        self.get_logger().info(f"STATUS: {message}")
        self.status_publisher.publish(String(data=message))

def main(args=None):
    rclpy.init(args=args)
    controller_node = SiteSentryController()
    
    # The node will only spin if the serial connection was successful
    if rclpy.ok():
        try:
            rclpy.spin(controller_node)
        except KeyboardInterrupt:
            pass
        finally:
            # Cleanly stop the robot on shutdown
            controller_node.get_logger().info("Shutting down. Sending stop command.")
            controller_node.send_serial_command('x')
            controller_node.destroy_node()
            rclpy.shutdown()

if __name__ == '__main__':
    main()
