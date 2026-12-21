const unsigned long DEBOUNCE_MS = 25;

Button bUp{PIN_UP, HIGH, HIGH, 0};
Button bDown{PIN_DOWN, HIGH, HIGH, 0};
Button bOk{PIN_OK, HIGH, HIGH, 0};

void setupButtons() {
  pinMode(PIN_UP, INPUT_PULLUP);
  pinMode(PIN_DOWN, INPUT_PULLUP);
  pinMode(PIN_OK, INPUT_PULLUP);
}

bool pressed(Button &b) {
  bool raw = digitalRead(b.pin);
  unsigned long now = millis();

  if (raw != b.lastRaw) {
    b.lastRaw = raw;
    b.changedAt = now;
  }
  if (raw != b.stable && now - b.changedAt >= DEBOUNCE_MS) {
    b.stable = raw;
    return b.stable == LOW;
  }
  return false;
}

void updateButtons() {
  if (pressed(bUp)) uiMove(-1);
  if (pressed(bDown)) uiMove(+1);
  if (pressed(bOk)) uiOk();
}
