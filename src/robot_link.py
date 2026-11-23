import time
import serial                 
import servo_settings as servo

SERIAL_PORT = "/dev/ttyUSB0"
BAUD_RATE = 115200
DRY_RUN = True           
STARTUP_WAIT_S = 2       

connection = None        