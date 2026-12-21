Adafruit_SSD1306 oled(128, 64, &Wire, -1);
bool displayOk = false;
bool dirty = false;

const int MODE_MENU = 0;
const int MODE_ELO = 1;
const int MODE_GAME = 2;
const int MODE_PROMO = 3;
int mode = MODE_MENU;

const int TEXT_MAX = 64;
char shownText[TEXT_MAX + 1] = "";

const int MENU_NEWGAME = 0;
const int MENU_ELO = 1;
const int MENU_QUIT = 2;
const int MENU_COUNT = 3;
int menuSel = 0;

const int ELO_MIN = 1400;
const int ELO_MAX = 2800;
const int ELO_STEP = 100;
int elo = 1500;

const char PROMO_LETTERS[] = {'Q', 'R', 'B', 'N'};
const char *PROMO_NAMES[] = {"Queen", "Rook", "Bishop", "Knight"};
const int PROMO_COUNT = 4;
int promoSel = 0;

void setupDisplay() {
  displayOk = oled.begin(SSD1306_SWITCHCAPVCC, OLED_ADDR);
  if (displayOk) {
    oled.setTextColor(SSD1306_WHITE);
  }
  dirty = true;
}

void setMode(int m) {
  mode = m;
  dirty = true;
}

void showText(const char *text) {
  if (strcmp(text, "MENU") == 0) {
    menuSel = 0;
    setMode(MODE_MENU);
    return;
  }
  strncpy(shownText, text, TEXT_MAX);
  shownText[TEXT_MAX] = '\0';
  if (mode != MODE_PROMO) {
    setMode(MODE_GAME);
  }
}

void askPromo() {
  promoSel = 0;
  setMode(MODE_PROMO);
}

void uiMove(int dir) {
  if (mode == MODE_MENU) {
    menuSel = (menuSel + dir + MENU_COUNT) % MENU_COUNT;
  } else if (mode == MODE_ELO) {
    elo = constrain(elo - dir * ELO_STEP, ELO_MIN, ELO_MAX);
  } else if (mode == MODE_PROMO) {
    promoSel = (promoSel + dir + PROMO_COUNT) % PROMO_COUNT;
  } else {
    return;
  }
  dirty = true;
}

void uiOk() {
  if (mode == MODE_GAME) {
    Serial.println("BTN OK");
  } else if (mode == MODE_MENU) {
    if (menuSel == MENU_NEWGAME) {
      Serial.println("MENU NEWGAME");
      strcpy(shownText, "Starting...");
      setMode(MODE_GAME);
    } else if (menuSel == MENU_ELO) {
      setMode(MODE_ELO);
    } else {
      Serial.println("MENU QUIT");
    }
  } else if (mode == MODE_ELO) {
    Serial.print("MENU ELO ");
    Serial.println(elo);
    setMode(MODE_MENU);
  } else if (mode == MODE_PROMO) {
    Serial.print("PROMO ");
    Serial.println(PROMO_LETTERS[promoSel]);
    setMode(MODE_GAME);
  }
}

void updateDisplay() {
  if (!dirty) return;
  dirty = false;
  if (!displayOk) return;

  oled.clearDisplay();
  oled.setCursor(0, 0);

  if (mode == MODE_MENU) {
    drawMenu();
  } else if (mode == MODE_ELO) {
    drawElo();
  } else if (mode == MODE_GAME) {
    drawText();
  } else if (mode == MODE_PROMO) {
    drawPromo();
  }

  oled.display();
}

void drawText() {
  oled.setTextSize(strlen(shownText) <= 40 ? 2 : 1);
  oled.print(shownText);
}

void drawMenu() {
  oled.setTextSize(2);
  for (int i = 0; i < MENU_COUNT; i++) {
    oled.print(i == menuSel ? ">" : " ");
    if (i == MENU_NEWGAME) {
      oled.println("New game");
    } else if (i == MENU_ELO) {
      oled.print("Elo ");
      oled.println(elo);
    } else {
      oled.println("Quit");
    }
  }
}

void drawElo() {
  oled.setTextSize(1);
  oled.println("ELO  (UP/DOWN, OK)");
  oled.setCursor(16, 28);
  oled.setTextSize(3);
  oled.print(elo);
}

void drawPromo() {
  oled.setTextSize(1);
  oled.println("PROMOTE TO:");
  oled.setTextSize(2);
  oled.setCursor(0, 12);
  oled.print(">");
  oled.println(PROMO_NAMES[promoSel]);
  oled.setCursor(8, 40);
  for (int i = 0; i < PROMO_COUNT; i++) {
    if (i == promoSel) {
      oled.setTextColor(SSD1306_BLACK, SSD1306_WHITE);
    }
    oled.print(PROMO_LETTERS[i]);
    oled.setTextColor(SSD1306_WHITE);
    if (i < PROMO_COUNT - 1) {
      oled.print("  ");
    }
  }
}
