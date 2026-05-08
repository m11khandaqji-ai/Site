#include <Wire.h>
#include <MPU6050.h>
#include "SparkFun_VL53L1X.h"

// ===== Motor Pins =====
#define ENA 12
#define IN1 31
#define IN2 33
#define ENB 13
#define IN3 35
#define IN4 37

// ===== Encoder Pins =====
#define ENC_RIGHT_A 19
#define ENC_RIGHT_B 28
#define ENC_LEFT_A  18
#define ENC_LEFT_B  46

// ===== TOF Pins =====
#define XSHUT_TOP 7
#define XSHUT_BOT 8

// ===== RIGHT MOTOR BIAS =====
#define RIGHT_BIAS 80

// ===== TOF vertical separation in mm =====
#define SENSOR_HEIGHT_MM 200.0

// ===== Sensors =====
MPU6050 mpu;
SFEVL53L1X tofTop;
SFEVL53L1X tofBot;

// ===== MPU6050 =====
float alphaAngle  = 0;   // floor tilt (α) from MPU — robot's own lean
float gyroZangle  = 0;
float targetAngle = 0;
unsigned long lastMPUtime = 0;

// ===== TOF =====
float distTop = 0;   // d2 in formula
float distBot = 0;   // d1 in formula
unsigned long lastTOFtime = 0;

// ===== Wall Tilt =====
float wallTilt = 0;  // θ_Final result in degrees

// ===== Base Speed =====
int baseSpeed = 170;

// ===== Encoder Counts =====
volatile long rightCount = 0;
volatile long leftCount  = 0;

// ===== Direction flag =====
volatile int driveDir = 0;

// ===== PID =====
float Kp  = 2.0;
float Ki  = 0.002;
float Kd  = 0.4;
float gKp = 0.5;

float errorSum  = 0;
float lastError = 0;
unsigned long lastTime  = 0;
unsigned long lastReset = 0;

char currentCommand = 'x';

// ===== Interrupts =====
void rightEncoder() {
  if (driveDir != 0) rightCount++;
}
void leftEncoder() {
  if (driveDir != 0) leftCount++;
}

// ===== Motor Functions =====
void setMotors(int l, int r) {
  analogWrite(ENA, constrain(abs(l), 0, 255));
  analogWrite(ENB, constrain(abs(r), 0, 255));
}

void goForward(int l, int r) {
  digitalWrite(IN1, LOW);  digitalWrite(IN2, HIGH);
  digitalWrite(IN3, HIGH); digitalWrite(IN4, LOW);
  setMotors(l, r);
}

void goBackward(int l, int r) {
  digitalWrite(IN1, HIGH); digitalWrite(IN2, LOW);
  digitalWrite(IN3, LOW);  digitalWrite(IN4, HIGH);
  setMotors(l, r);
}

void turnLeft() {
  driveDir = 0;
  digitalWrite(IN1, HIGH); digitalWrite(IN2, LOW);
  digitalWrite(IN3, HIGH); digitalWrite(IN4, LOW);
  setMotors(baseSpeed, baseSpeed);
}

void turnRight() {
  driveDir = 0;
  digitalWrite(IN1, LOW);  digitalWrite(IN2, HIGH);
  digitalWrite(IN3, LOW);  digitalWrite(IN4, HIGH);
  setMotors(baseSpeed, baseSpeed);
}

void stopMotors() {
  driveDir = 0;
  setMotors(0, 0);
}

// ===== Reset PID =====
void resetPID() {
  rightCount = 0;
  leftCount  = 0;
  errorSum   = 0;
  lastError  = 0;
  lastTime   = millis();
  lastReset  = millis();
}

// ===== Read MPU6050 =====
// Only used for α (floor tilt) and gyro heading lock
void readMPU() {
  unsigned long now = millis();
  float dt = (now - lastMPUtime) / 1000.0;
  if (dt < 0.01) return;
  lastMPUtime = now;

  int16_t ax, ay, az, gx, gy, gz;
  mpu.getMotion6(&ax, &ay, &az, &gx, &gy, &gz);

  // α = robot's own floor tilt — used to correct wall tilt reading
  alphaAngle = atan2(ay, az) * 180.0 / PI;

  // Gyro Z for heading lock during straight movement
  float gyroZ = gz / 131.0;
  if (abs(gyroZ) > 0.8)
    gyroZangle += gyroZ * dt;
}

// ===== Read TOF + Calculate Wall Tilt =====
// Formula: θ_Final = atan((d1 - d2) / h) - α
// d1 = bottom sensor (distBot), d2 = top sensor (distTop), h = 200mm
void readTOFandTilt() {
  unsigned long now = millis();
  if (now - lastTOFtime < 200) return;
  lastTOFtime = now;

  bool newTop = false, newBot = false;

  if (tofTop.checkForDataReady()) {
    float t = tofTop.getDistance();
    if (t > 0 && t < 4000) { distTop = t; newTop = true; }
    tofTop.clearInterrupt();
  }
  if (tofBot.checkForDataReady()) {
    float b = tofBot.getDistance();
    if (b > 0 && b < 4000) { distBot = b; newBot = true; }
    tofBot.clearInterrupt();
  }

  // Recalculate tilt whenever either sensor updates
  if (newTop || newBot) {
    float ratio    = (distBot - distTop) / SENSOR_HEIGHT_MM;
    float tiltRaw  = atan(ratio) * 180.0 / PI;  // in degrees
    wallTilt       = tiltRaw - alphaAngle;        // subtract floor tilt (α)
  }
}

// ===== Handle Serial =====
// 'r' command → robot is at a measurement point, print tilt reading for RPi
void handleSerial() {
  while (Serial.available() > 0) {
    char c = Serial.read();

    if (c == 'w' || c == 's' || c == 'a' || c == 'd' || c == 'x' || c == 'r') {
      currentCommand = c;

      if (c == 'w') {
        resetPID();
        driveDir    = 1;
        targetAngle = gyroZangle;
        Serial.println("Forward");
        goForward(baseSpeed, baseSpeed + RIGHT_BIAS);
      }
      else if (c == 's') {
        resetPID();
        driveDir    = -1;
        targetAngle = gyroZangle;
        Serial.println("Backward");
        goBackward(baseSpeed, baseSpeed + RIGHT_BIAS);
      }
      else if (c == 'a') {
        resetPID();
        Serial.println("Left");
        turnLeft();
      }
      else if (c == 'd') {
        resetPID();
        Serial.println("Right");
        turnRight();
      }
      else if (c == 'x') {
        resetPID();
        Serial.println("STOP");
        stopMotors();
      }
      else if (c == 'r') {
        // RPi sends 'r' when robot reaches a measurement point
        // Arduino stops, takes a fresh averaged reading, prints result
        stopMotors();
        driveDir = 0;
        Serial.println("MEASURING");

        // Average 5 readings over ~1 second for accuracy
        float tiltSum = 0;
        int   samples = 5;
        for (int i = 0; i < samples; i++) {
          delay(200);
          readTOFandTilt();
          tiltSum += wallTilt;
        }
        float avgTilt = tiltSum / samples;

        // Print in a parseable format for the RPi
        // RPi reads this line and forwards to Telegram + web dashboard
        Serial.print("TILT:");
        Serial.print(avgTilt, 2);  // 2 decimal places
        Serial.print("|TOP:");
        Serial.print(distTop, 0);
        Serial.print("mm|BOT:");
        Serial.print(distBot, 0);
        Serial.println("mm");

        currentCommand = 'x'; // stay stopped after measurement
      }
    }
  }
}

// ===== PID =====
void applyPID() {
  if (currentCommand == 'x' || currentCommand == 'r') {
    stopMotors();
    return;
  }
  if (currentCommand != 'w' && currentCommand != 's') return;

  unsigned long now = millis();
  float dt = (now - lastTime) / 1000.0;
  if (dt < 0.02) return;
  lastTime = now;

  // Layer 1: Encoder PID
  float encError = (float)(leftCount - rightCount);
  errorSum      += encError * dt;
  errorSum       = constrain(errorSum, -80, 80);
  float dError   = (encError - lastError) / dt;
  float encCorr  = (Kp * encError) + (Ki * errorSum) + (Kd * dError);
  lastError      = encError;
  encCorr        = constrain(encCorr, -60, 60);

  // Layer 2: Gyro PID (only when encoder error is small)
  float gyroCorr = 0;
  if (abs(encError) < 5) {
    float headingErr = gyroZangle - targetAngle;
    gyroCorr = constrain(gKp * headingErr, -15, 15);
  }

  float totalCorr = constrain(encCorr + gyroCorr, -60, 60);

  int leftSpd  = baseSpeed - (int)totalCorr;
  int rightSpd = baseSpeed + (int)totalCorr + RIGHT_BIAS;

  leftSpd  = constrain(leftSpd,  60, 255);
  rightSpd = constrain(rightSpd, 120, 255);

  // Soft reset every 2s
  if (now - lastReset > 2000) {
    long gap   = leftCount - rightCount;
    leftCount  = (gap > 0) ?  gap : 0;
    rightCount = (gap < 0) ? -gap : 0;
    errorSum   = constrain(errorSum * 0.5, -40, 40);
    lastReset  = now;
  }

  // Debug every 500ms
  static unsigned long lastPrint = 0;
  if (now - lastPrint > 500) {
    lastPrint = now;
    Serial.print("encErr:"); Serial.print(encError);
    Serial.print(" | gyroErr:"); Serial.print(gyroZangle - targetAngle);
    Serial.print(" | wallTilt:"); Serial.print(wallTilt, 2);
    Serial.print("deg | Top:"); Serial.print(distTop, 0);
    Serial.print("mm | Bot:"); Serial.print(distBot, 0);
    Serial.print("mm | Lspd:"); Serial.print(leftSpd);
    Serial.print(" | Rspd:"); Serial.println(rightSpd);
  }

  if (currentCommand == 'w')
    goForward(leftSpd, rightSpd);
  else
    goBackward(leftSpd, rightSpd);
}

// ===== Setup =====
void setup() {
  Serial.begin(9600);
  Wire.begin();
  Serial.println("====== ROBOT INIT ======");

  mpu.initialize();
  if (mpu.testConnection())
    Serial.println("MPU6050 Ready");
  else
    Serial.println("MPU6050 FAILED");

  pinMode(XSHUT_TOP, OUTPUT);
  pinMode(XSHUT_BOT, OUTPUT);
  digitalWrite(XSHUT_TOP, LOW);
  digitalWrite(XSHUT_BOT, LOW);
  delay(100);

  digitalWrite(XSHUT_TOP, HIGH);
  delay(150);
  if (tofTop.begin() == 0) {
    tofTop.setI2CAddress(0x30);
    tofTop.startRanging();
    Serial.println("TOF Top Ready (0x30)");
  } else {
    Serial.println("TOF Top FAILED");
  }

  digitalWrite(XSHUT_BOT, HIGH);
  delay(150);
  if (tofBot.begin() == 0) {
    tofBot.startRanging();
    Serial.println("TOF Bot Ready (0x29)");
  } else {
    Serial.println("TOF Bot FAILED");
  }

  pinMode(ENA, OUTPUT); pinMode(IN1, OUTPUT); pinMode(IN2, OUTPUT);
  pinMode(ENB, OUTPUT); pinMode(IN3, OUTPUT); pinMode(IN4, OUTPUT);

  pinMode(ENC_RIGHT_A, INPUT_PULLUP);
  pinMode(ENC_RIGHT_B, INPUT_PULLUP);
  pinMode(ENC_LEFT_A,  INPUT_PULLUP);
  pinMode(ENC_LEFT_B,  INPUT_PULLUP);

  attachInterrupt(digitalPinToInterrupt(ENC_RIGHT_A), rightEncoder, CHANGE);
  attachInterrupt(digitalPinToInterrupt(ENC_LEFT_A),  leftEncoder,  CHANGE);

  lastTime    = millis();
  lastReset   = millis();
  lastMPUtime = millis();
  lastTOFtime = millis();

  Serial.println("====== READY ======");
  Serial.println("w=forward | s=backward | a=left | d=right | x=stop | r=read tilt");
}

// ===== Loop =====
void loop() {
  readMPU();
  readTOFandTilt();
  handleSerial();
  applyPID();
}