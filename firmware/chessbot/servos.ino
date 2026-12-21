Adafruit_PWMServoDriver pwm(PCA_ADDR);

void setupServos() {
  pwm.begin();
  pwm.setPWMFreq(50);
}

void setServo(int channel, int ticks) {
  pwm.setPWM(channel, 0, ticks);
}

void servosOff() {
  for (int ch = CH_SHOULDER; ch <= CH_GRIPPER; ch++) {
    pwm.setPWM(ch, 0, 4096);
  }
}
