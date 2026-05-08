import rclpy
from rclpy.node import Node
from std_msgs.msg import String

class DashboardNode(Node):
    def __init__(self):
        super().__init__('dashboard_node')
        
        # هون الداشبورد بتفتح "أذنها" وبتتسمع على نفس التردد اللي بتبث عليه الكاميرا
        self.subscription = self.create_subscription(
            String,
            'sitesentry_alerts',
            self.listener_callback,
            10)
        self.subscription  # منع تحذيرات بايثون
        
        self.get_logger().info('🖥️ Dashboard is ready! Waiting for Vision System alerts...')

    def listener_callback(self, msg):
        # أول ما توصل إشارة، الداشبورد بتستلمها وبتوثقها
        self.get_logger().info(f'✅ Logged to Database: "{msg.data}"')
        
        # هون سامي وبتول بيقدروا يضيفوا كود يوقف الروبوت أو يعرض الإشارة على الشاشة

def main(args=None):
    rclpy.init(args=args)
    dashboard_subscriber = DashboardNode()
    
    try:
        rclpy.spin(dashboard_subscriber)
    except KeyboardInterrupt:
        pass
    finally:
        dashboard_subscriber.destroy_node()
        rclpy.shutdown()

if __name__ == '__main__':
    main()