import cv2
from ultralytics import YOLO

print("Loading YOLO model... (This might take a minute the first time)")
model = YOLO('best.pt')

print("Opening camera...")
cap = cv2.VideoCapture(0)

# نعطي الكاميرا ثانية لتسخن وتضبط الإضاءة
cv2.waitKey(1000)

ret, frame = cap.read()

if ret:
    print("Picture taken! Running AI...")
    results = model(frame)
    annotated_frame = results[0].plot()
    
    # حفظ الصورة في المجلد المشترك
    cv2.imwrite("test_yolo_output.jpg", annotated_frame)
    print("Success! Check 'test_yolo_output.jpg' in your Desktop folder.")
else:
    print("Error: Could not read from camera.")

cap.release()