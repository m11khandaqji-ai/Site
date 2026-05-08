#!/bin/bash

# =================================================================
# SiteSentry Master Startup Script
# =================================================================
# This script orchestrates the launch of all ROS 2 nodes and 
# services required for the SiteSentry autonomous audit robot.
# =================================================================

echo "--- Starting SiteSentry System ---"

# --- 1. Source ROS 2 Environment ---
# Update this path if your ROS 2 installation is in a different location.
source /opt/ros/humble/setup.bash

# Source the local workspace where the custom ROS 2 packages are located.
# This assumes the script is run from the root of the SiteSentry_Project directory.
if [ -f "ros2_ws/install/setup.bash" ]; then
    source ros2_ws/install/setup.bash
    echo "Sourced local ROS 2 workspace."
else
    echo "Warning: Local ROS 2 workspace setup file not found. Some nodes may not launch correctly."
fi

# --- 2. Launch Core ROS 2 Nodes ---
# Use gnome-terminal to open new tabs for each process for easy monitoring.
# The --working-directory flag ensures that nodes can find relative paths.

# -- TAB 1: Main Controller Node --
echo "Launching SiteSentry Controller Node..."
gnome-terminal --tab --title="SiteSentry Controller" --working-directory="$PWD" -- bash -c "python3 sitesentry_controller.py; exec bash"

# -- TAB 2: LiDAR Mapping & Obstacle Avoidance --
# This launch file is expected to start the SLAM/mapping and navigation stack.
echo "Launching LiDAR Mapping and Navigation..."
gnome-terminal --tab --title="LiDAR & Navigation" --working-directory="$PWD" -- bash -c "ros2 launch SITESENTRY_ros2_launch.py; exec bash"

# -- TAB 3: YOLOv8 Vision System --
# This node handles object detection (e.g., for electrical sockets).
echo "Launching YOLOv8 Vision Node..."
gnome-terminal --tab --title="Vision System" --working-directory="$PWD" -- bash -c "python3 vision_node.py; exec bash"

# -- TAB 4: Telegram Bot Interface --
# This script runs the bot for user interaction.
echo "Launching Telegram Bot Interface..."
gnome-terminal --tab --title="Telegram Bot" --working-directory="$PWD" -- bash -c "python3 telegram_bot.py; exec bash"

# -- TAB 5: Web Dashboard Node --
# This script provides the backend for the local web dashboard.
echo "Launching Web Dashboard Node..."
gnome-terminal --tab --title="Dashboard Node" --working-directory="$PWD" -- bash -c "python3 dashboard_node.py; exec bash"


echo "--- All SiteSentry components launched in separate terminals. ---"
echo "You can now monitor each process in its respective tab."
echo "To stop all processes, you can use the sitesentry_stop.sh script."
