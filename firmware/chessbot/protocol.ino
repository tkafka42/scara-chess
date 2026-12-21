const int CMD_MAX = 64;
char lineBuf[CMD_MAX + 1];
int lineLen = 0;
bool lineTooLong = false;

void readSerial() {
  while (Serial.available() > 0) {
    char c = Serial.read();

    if (c == '\r') continue;

    if (c == '\n') {
      lineBuf[lineLen] = '\0';
      if (lineTooLong) {
        Serial.println("ERR line too long");
      } else if (lineLen > 0) {
        handleLine(lineBuf);
      }
      lineLen = 0;
      lineTooLong = false;
      continue;
    }

    if (lineLen < CMD_MAX) {
      lineBuf[lineLen++] = c;
    } else {
      lineTooLong = true;
    }
  }
}

bool isCommand(const char *line, const char *word) {
  int n = strlen(word);
  return strncmp(line, word, n) == 0 && (line[n] == ' ' || line[n] == '\0');
}

void handleLine(const char *line) {
  if (isCommand(line, "PING")) {
    Serial.println("OK");
  } else if (isCommand(line, "SERVO")) {
    cmdServo(line);
  } else if (isCommand(line, "OFF")) {
    servosOff();
    Serial.println("OK");
  } else if (isCommand(line, "SHOW")) {
    cmdShow(line);
  } else if (isCommand(line, "ASK")) {
    cmdAsk(line);
  } else {
    Serial.println("ERR unknown command");
  }
}

void cmdServo(const char *line) {
  int ch, ticks;
  if (sscanf(line, "SERVO %d %d", &ch, &ticks) != 2) {
    Serial.println("ERR bad arguments");
    return;
  }
  if (ch < 0 || ch > 15 || ticks < TICKS_MIN || ticks > TICKS_MAX) {
    Serial.println("ERR out of range");
    return;
  }
  setServo(ch, ticks);
  Serial.println("OK");
}

void cmdShow(const char *line) {
  const char *text = line + 4;
  if (*text == ' ') text++;
  showText(text);
  Serial.println("OK");
}

void cmdAsk(const char *line) {
  if (strcmp(line, "ASK PROMO") == 0) {
    Serial.println("OK");
    askPromo();
  } else {
    Serial.println("ERR unknown question");
  }
}
