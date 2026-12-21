#include <Wire.h>
#include <Adafruit_PWMServoDriver.h>
#include <Adafruit_GFX.h>
#include <Adafruit_SSD1306.h>

const int PIN_SDA = 21;
const int PIN_SCL = 22;
const int PIN_UP = 32;
const int PIN_DOWN = 33;
const int PIN_OK = 25;

const uint8_t PCA_ADDR = 0x40;
const uint8_t OLED_ADDR = 0x3C;

const long BAUD = 115200;

const int TICKS_MIN = 102;
const int TICKS_MAX = 512;

const int CH_SHOULDER = 0;
const int CH_ELBOW = 1;
const int CH_Z = 2;
const int CH_GRIPPER = 3;

struct Button {
  int pin;
  bool stable;
  bool lastRaw;
  unsigned long changedAt;
};

void setup() {
  Serial.begin(BAUD);
  Wire.begin(PIN_SDA, PIN_SCL);

  setupServos();
  setupDisplay();
  setupButtons();

  Serial.println("READY");
}

void loop() {
  readSerial();
  updateButtons();
  updateDisplay();
}
