import cv2
from ultralytics import YOLO

def test_camera(camera_index=0):
    """
    Tests the camera connected to the Raspberry Pi.
    
    Args:
        camera_index (int): The index of the camera. 0 is usually the default.
                            If you have multiple cameras, you might need to try 1, 2, etc.
    """
    print(f"Attempting to access camera at index {camera_index}...")
    
    # Create a VideoCapture object
    cap = cv2.VideoCapture(camera_index)
    
    # Check if the camera opened successfully
    if not cap.isOpened():
        print(f"Error: Could not open camera at index {camera_index}.")
        print("Please check the following:")
        print("1. The camera is securely connected to the Raspberry Pi's CSI or USB port.")
        print("2. The camera is enabled in the Raspberry Pi configuration (sudo raspi-config).")
        print("3. The correct camera index is being used.")
        return
        
    print("Camera opened successfully! Displaying video feed.")
    print("Press 'q' to quit.")
    
    while True:
        # Capture frame-by-frame
        ret, frame = cap.read()
        
        # if frame is read correctly ret is True
        if not ret:
            print("Error: Can't receive frame (stream end?). Exiting ...")
            break
            
        # Display the resulting frame
        cv2.imshow('Camera Test - Press "q" to quit', frame)
        
        # Wait for the 'q' key to be pressed to exit
        if cv2.waitKey(1) == ord('q'):
            break
            
    # When everything done, release the capture and destroy windows
    cap.release()
    cv2.destroyAllWindows()
    print("Video feed closed.")

# تحميل العقل 
model = YOLO('best.pt')

cap = cv2.VideoCapture(0)

# إعدادات السرعة
cap.set(cv2.CAP_PROP_FRAME_WIDTH, 640)
cap.set(cv2.CAP_PROP_FRAME_HEIGHT, 480)
cap.set(cv2.CAP_PROP_BUFFERSIZE, 1)

print("Starting SiteSentry (1-Meter Range)... Press 'q' to exit.")

frame_count = 0
last_results = None

while True:
    ret, frame = cap.read()
    if not ret:
        print("Failed to grab frame")
        break

    frame_count += 1

    # الخدعة لمسافة متر:
    # imgsz=320 (حجم صغير وسريع جداً لأن السوكيت قريب وواضح)
    # conf=0.4 (الروبوت لازم يكون متأكد 40% وفوق عشان يرسم المربع)
    if frame_count % 2 != 0 or last_results is None:
        last_results = model.predict(frame, conf=0.4, imgsz=320, verbose=False)

    annotated_frame = last_results[0].plot()

    cv2.imshow("SiteSentry - 1 Meter Demo", annotated_frame)

    if cv2.waitKey(1) & 0xFF == ord('q'):
        break

cap.release()
cv2.destroyAllWindows()