FROM ros:humble-ros-core

ENV DEBIAN_FRONTEND=noninteractive
ENV LANG=C.UTF-8
ENV LC_ALL=C.UTF-8

SHELL ["/bin/bash", "-c"]

RUN apt-get update && apt-get upgrade -y && \
    apt-get install -y \
    build-essential git cmake python3-pip python3-colcon-common-extensions \
    python3-dev curl wget nano htop \
    ros-humble-rclpy ros-humble-std-msgs ros-humble-geometry-msgs \
    ros-humble-sensor-msgs ros-humble-nav-msgs ros-humble-tf2 \
    ros-humble-tf2-ros ros-humble-tf2-geometry-msgs \
    ros-humble-slam-toolbox ros-humble-navigation2 ros-humble-nav2-bringup \
    ros-humble-perception-pcl ros-humble-rosbridge-suite \
    libusb-1.0-0-dev libusb-dev uvccapture ffmpeg v4l-utils && \
    rm -rf /var/lib/apt/lists/*

# قسمنا التحميل وأعطيناه وقت طويل عشان ما يفصل
RUN pip3 install --default-timeout=1000 --no-cache-dir torch torchvision onnx onnxruntime
RUN pip3 install --default-timeout=1000 --no-cache-dir ultralytics python-telegram-bot pyserial numpy opencv-python

RUN mkdir -p /root/ros2_ws/src && \
    cd /root/ros2_ws && \
    source /opt/ros/humble/setup.bash && \
    colcon build --symlink-install

RUN echo '#!/bin/bash\n\
source /opt/ros/humble/setup.bash\n\
source /root/ros2_ws/install/setup.bash\n\
export ROS_DOMAIN_ID=${ROS_DOMAIN_ID:-1}\n\
exec "$@"' > /entrypoint.sh && \
    chmod +x /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]
CMD ["/bin/bash"]