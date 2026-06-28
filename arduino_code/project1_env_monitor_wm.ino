// ============================================================
//  PROJECT 1: SMART INDOOR ENVIRONMENT MONITORING & CONTROL
//  Course  : STTHK3113 Sensor Based System
//  Student : Nur Fatini Binti Mahamad Razali (301193)
//  Board   : ESP32 30-Pin Type C
//  WiFi    : WiFiManager captive portal (no hardcoded credentials)
// ============================================================
//  PIN SUMMARY:
//  OLED SSD1306 : SDA=21, SCL=22
//  DHT11        : DATA=4
//  MQ-2         : AO=34
//  LDR          : AO=35
//  Sound Mic    : AO=32
//  HC-SR04      : TRIG=5, ECHO=18
//  Relay        : IN=26  (controls fan)
//  Buzzer       : +=27
//
//  FIRST TIME SETUP:
//  1. Upload this code
//  2. ESP32 creates "EnvMonitor_Setup" WiFi
//  3. Connect phone/Mac to "EnvMonitor_Setup"
//  4. Browser opens automatically → enter your WiFi details
//  5. ESP32 saves and connects — done!
// ============================================================

#include <Wire.h>
#include <Adafruit_GFX.h>
#include <Adafruit_SSD1306.h>
#include <DHT.h>
#include <WiFi.h>
#include <WiFiManager.h>
#include <WebServer.h>
#include <HTTPClient.h>
#include <Preferences.h>

// ---------- OLED ----------
#define SCREEN_WIDTH 128
#define SCREEN_HEIGHT 64
#define OLED_RESET   -1
Adafruit_SSD1306 display(SCREEN_WIDTH, SCREEN_HEIGHT, &Wire, OLED_RESET);

// ---------- DHT11 ----------
#define DHTPIN  4
#define DHTTYPE DHT11
DHT dht(DHTPIN, DHTTYPE);

// ---------- HC-SR04 ----------
#define TRIG_PIN 5
#define ECHO_PIN 18

// ---------- Analog Sensors ----------
#define MQ2_PIN   34
#define LDR_PIN   35
#define SOUND_PIN 32

// ---------- Outputs ----------
#define RELAY_PIN  26
#define BUZZER_PIN 27

// ---------- Flask server ----------
// ⚠️ Update this to your Mac IP after connecting to WiFi
// Check your Mac IP: terminal → ipconfig getifaddr en0
const char* FLASK_URL = "http://172.20.10.8:5000/api/sensor";
const char* DEVICE_ID = "ESP32_ENV_01";

// ---------- Flask upload ----------
unsigned long lastUpload   = 0;
const int     UPLOAD_EVERY = 10000;
bool          flaskOK      = false;

// ---------- Web Server (for dashboard at ESP32 IP) ----------
WebServer server(80);

// ---------- Preferences ----------
Preferences prefs;

// ---------- Thresholds ----------
float TEMP_WARNING     = 30.0;
float TEMP_CRITICAL    = 35.0;
int   HUMI_WARNING     = 70;
int   GAS_WARNING      = 1000;
int   GAS_CRITICAL     = 2500;
int   LIGHT_LOW        = 500;
int   LIGHT_HIGH       = 3500;
int   SOUND_THRESHOLD  = 300;
int   PRESENCE_CM      = 100;
bool  BUZZER_ENABLED   = true;

// ---------- Sensor readings ----------
float temperature  = 0;
float humidity     = 0;
int   gasRaw       = 0;
int   ldrRaw       = 0;
int   soundRaw     = 0;
float presenceCM   = 999;
String airQuality  = "Good";
String lightStatus = "Normal";
String alertLevel  = "SAFE";
bool  relayActive  = false;
bool  fanManual    = false;

// ---------- Data log ----------
struct Reading {
  float temp, humi;
  int   gas, ldr, sound;
  float presence;
  String alert;
  unsigned long ms;
};
Reading dataLog[20];
int logIndex = 0;
int logCount = 0;

// ---------- Analysis stats ----------
float tempSum = 0; int tempN = 0;
float humiSum = 0; int humiN = 0;
int   warnCount = 0;
int   critCount = 0;
float tempMax = -99, tempMin = 99;
float humiMax = -99, humiMin = 99;

int oledPage = 0;

// ============================================================
//  SETUP
// ============================================================
void setup() {
  Serial.begin(115200);
  Serial.println("\n=== Smart Indoor Environment Monitor ===");

  pinMode(RELAY_PIN,  OUTPUT);
  pinMode(BUZZER_PIN, OUTPUT);
  pinMode(TRIG_PIN,   OUTPUT);
  pinMode(ECHO_PIN,   INPUT);
  digitalWrite(RELAY_PIN,  HIGH);
  digitalWrite(BUZZER_PIN, LOW);

  loadSettings();
  initOLED();
  dht.begin();
  delay(2000);

  connectWiFi();
  setupRoutes();
  server.begin();

  Serial.println("System ready!");
  Serial.println("Dashboard: http://" + WiFi.localIP().toString());
}

// ============================================================
//  MAIN LOOP
// ============================================================
void loop() {
  server.handleClient();

  unsigned long now = millis();

  static unsigned long lastRead = 0;
  if (now - lastRead >= 2000) {
    lastRead = now;
    readSensors();
    classifySensors();
    determineAlert();
    controlOutputs();
    updateStats();
    saveLog();
    printSerial();
  }

  // Upload to Flask every 10s
  if (flaskOK && (now - lastUpload >= (unsigned long)UPLOAD_EVERY)) {
    lastUpload = now;
    uploadToFlask();
  }

  static unsigned long lastOLED = 0;
  if (now - lastOLED >= 3000) {
    lastOLED = now;
    oledPage = (oledPage + 1) % 4;
    updateOLED();
  }
}

// ============================================================
//  WIFI — WiFiManager captive portal
// ============================================================
void connectWiFi() {
  display.clearDisplay();
  display.setTextSize(1);
  display.setCursor(0, 0);
  display.println("== WiFi Setup ==");
  display.println("");
  display.println("Connect to WiFi:");
  display.println("EnvMonitor_Setup");
  display.println("Pass: 12345678");
  display.println("");
  display.println("Then open browser");
  display.display();

  WiFiManager wm;

  // Custom timeout — if no one connects in 3 min, restart
  wm.setConfigPortalTimeout(180);

  // Try to auto-connect with saved credentials first
  // If fails, open captive portal "EnvMonitor_Setup"
  bool connected = wm.autoConnect("EnvMonitor_Setup", "12345678");

  if (!connected) {
    Serial.println("WiFi connection failed. Restarting...");
    display.clearDisplay();
    display.setCursor(0, 0);
    display.println("WiFi failed!");
    display.println("Restarting...");
    display.display();
    delay(2000);
    ESP.restart();
  }

  flaskOK = true;
  Serial.println("WiFi connected!");
  Serial.println("IP: " + WiFi.localIP().toString());

  display.clearDisplay();
  display.setCursor(0, 0);
  display.println("== WiFi Connected ==");
  display.println("");
  display.println("IP Address:");
  display.println(WiFi.localIP().toString());
  display.println("");
  display.println("Flask: " + String(FLASK_URL));
  display.display();
  delay(3000);
}

// ============================================================
//  FLASK UPLOAD
// ============================================================
void uploadToFlask() {
  if (WiFi.status() != WL_CONNECTED) {
    flaskOK = false;
    return;
  }

  HTTPClient http;
  http.begin(FLASK_URL);
  http.addHeader("Content-Type", "application/json");
  http.setTimeout(5000);

  String payload = "{";
  payload += "\"device_id\":\"" + String(DEVICE_ID) + "\",";
  payload += "\"temperature\":"    + String(temperature, 1)  + ",";
  payload += "\"humidity\":"       + String(humidity, 1)     + ",";
  payload += "\"gas_raw\":"        + String(gasRaw)          + ",";
  payload += "\"air_quality\":\""  + airQuality              + "\",";
  payload += "\"ldr_raw\":"        + String(ldrRaw)          + ",";
  payload += "\"light_status\":\"" + lightStatus             + "\",";
  payload += "\"sound_raw\":"      + String(soundRaw)        + ",";
  payload += "\"presence_cm\":"    + String(presenceCM, 1)   + ",";
  payload += "\"alert_level\":\""  + alertLevel              + "\",";
  payload += "\"relay_active\":"   + String(relayActive ? "true" : "false");
  payload += "}";

  int code = http.POST(payload);
  if (code == 200) {
    Serial.println("Flask upload OK");
  } else {
    Serial.println("Flask upload failed: HTTP " + String(code));
    if (code < 0) flaskOK = false;
  }
  http.end();
}

// ============================================================
//  SENSOR READING
// ============================================================
void readSensors() {
  float h = dht.readHumidity();
  float t = dht.readTemperature();
  if (!isnan(h)) humidity    = h;
  if (!isnan(t)) temperature = t;

  long gSum = 0;
  for (int i = 0; i < 10; i++) { gSum += analogRead(MQ2_PIN); delay(5); }
  gasRaw = gSum / 10;

  long lSum = 0;
  for (int i = 0; i < 10; i++) { lSum += analogRead(LDR_PIN); delay(5); }
  ldrRaw = lSum / 10;

  int soundPeak = 0, soundMin = 4095;
  unsigned long sStart = millis();
  while (millis() - sStart < 100) {
    int s = analogRead(SOUND_PIN);
    if (s > soundPeak) soundPeak = s;
    if (s < soundMin)  soundMin  = s;
    delayMicroseconds(500);
  }
  soundRaw = (soundRaw * 0.3) + ((soundPeak - soundMin) * 0.7);

  float dSum = 0; int dCount = 0;
  for (int i = 0; i < 3; i++) {
    float d = getDistance();
    if (d < 999) { dSum += d; dCount++; }
    delay(60);
  }
  presenceCM = dCount > 0 ? dSum / dCount : 999;
}

float getDistance() {
  digitalWrite(TRIG_PIN, LOW);
  delayMicroseconds(2);
  digitalWrite(TRIG_PIN, HIGH);
  delayMicroseconds(10);
  digitalWrite(TRIG_PIN, LOW);
  long dur = pulseIn(ECHO_PIN, HIGH, 30000);
  if (dur == 0) return 999;
  return (dur * 0.0343) / 2.0;
}

// ============================================================
//  CLASSIFICATION
// ============================================================
void classifySensors() {
  if      (gasRaw >= GAS_CRITICAL) airQuality = "Dangerous";
  else if (gasRaw >= GAS_WARNING)  airQuality = "Moderate";
  else                             airQuality = "Good";

  if      (ldrRaw <= LIGHT_LOW)  lightStatus = "Dark";
  else if (ldrRaw >= LIGHT_HIGH) lightStatus = "Bright";
  else                           lightStatus = "Normal";
}

void determineAlert() {
  bool critical = false;
  bool warning  = false;

  if (temperature >= TEMP_CRITICAL)     critical = true;
  else if (temperature >= TEMP_WARNING) warning  = true;
  if (humidity >= HUMI_WARNING)         warning  = true;
  if (gasRaw >= GAS_CRITICAL)           critical = true;
  else if (gasRaw >= GAS_WARNING)       warning  = true;
  if (soundRaw >= SOUND_THRESHOLD)      warning  = true;

  if      (critical) alertLevel = "CRITICAL";
  else if (warning)  alertLevel = "WARNING";
  else               alertLevel = "SAFE";
}

// ============================================================
//  OUTPUTS
// ============================================================
void controlOutputs() {
  if (!fanManual) {
    if (alertLevel == "CRITICAL" || alertLevel == "WARNING") {
      digitalWrite(RELAY_PIN, LOW); relayActive = true;
    } else {
      digitalWrite(RELAY_PIN, HIGH); relayActive = false;
    }
  }

  if (!BUZZER_ENABLED) { digitalWrite(BUZZER_PIN, LOW); return; }
  if (alertLevel == "CRITICAL") {
    for (int i = 0; i < 3; i++) {
      digitalWrite(BUZZER_PIN, HIGH); delay(100);
      digitalWrite(BUZZER_PIN, LOW);  delay(100);
    }
  } else if (alertLevel == "WARNING") {
    digitalWrite(BUZZER_PIN, HIGH); delay(200);
    digitalWrite(BUZZER_PIN, LOW);
  } else {
    digitalWrite(BUZZER_PIN, LOW);
  }
}

// ============================================================
//  STATS & LOG
// ============================================================
void updateStats() {
  tempSum += temperature; tempN++;
  humiSum += humidity;    humiN++;
  if (temperature > tempMax) tempMax = temperature;
  if (temperature < tempMin) tempMin = temperature;
  if (humidity > humiMax)    humiMax = humidity;
  if (humidity < humiMin)    humiMin = humidity;
  if (alertLevel == "WARNING")  warnCount++;
  if (alertLevel == "CRITICAL") critCount++;
}

void saveLog() {
  dataLog[logIndex % 20] = {
    temperature, humidity, gasRaw, ldrRaw,
    soundRaw, presenceCM, alertLevel, millis()
  };
  logIndex++;
  if (logCount < 20) logCount++;
}

// ============================================================
//  WEB ROUTES
// ============================================================
void setupRoutes() {
  server.on("/",             handleDashboard);
  server.on("/api/latest",   handleAPILatest);
  server.on("/api/history",  handleAPIHistory);
  server.on("/api/analysis", handleAPIAnalysis);
  server.on("/settings", HTTP_GET,  handleSettingsPage);
  server.on("/settings", HTTP_POST, handleSettingsSave);
  server.on("/fan/on",       handleFanOn);
  server.on("/fan/off",      handleFanOff);
  server.on("/fan/auto",     handleFanAuto);
  server.on("/reset-wifi",   handleResetWifi);
}

// ============================================================
//  DASHBOARD
// ============================================================
void handleDashboard() {
  String alertColor = "#27ae60", alertBg = "#eafaf1";
  if (alertLevel == "WARNING")  { alertColor = "#e67e22"; alertBg = "#fef9e7"; }
  if (alertLevel == "CRITICAL") { alertColor = "#e74c3c"; alertBg = "#fdedec"; }
  String person = (presenceCM < PRESENCE_CM) ? "Detected" : "Not detected";

  String html = "<!DOCTYPE html><html><head>";
  html += "<meta charset='UTF-8'><meta name='viewport' content='width=device-width,initial-scale=1'>";
  html += "<meta http-equiv='refresh' content='5'><title>EnvMonitor</title>";
  html += "<style>*{box-sizing:border-box;margin:0;padding:0}body{font-family:Arial,sans-serif;background:#f5f6fa;color:#2d3436}.header{background:#2d3436;color:#fff;padding:14px 18px}.header h1{font-size:18px;font-weight:600}.header p{font-size:11px;opacity:0.6;margin-top:3px}.alert-bar{padding:12px 18px;text-align:center;font-size:16px;font-weight:700;background:" + alertBg + ";color:" + alertColor + ";border-bottom:2px solid " + alertColor + "}.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(140px,1fr));gap:10px;padding:14px}.card{background:#fff;border-radius:10px;padding:14px;text-align:center;box-shadow:0 1px 4px rgba(0,0,0,0.08)}.card .lbl{font-size:11px;color:#999;margin-bottom:4px}.card .val{font-size:22px;font-weight:700;color:#2d3436}.card .unit{font-size:11px;color:#bbb}.card .tag{display:inline-block;font-size:11px;font-weight:600;padding:2px 8px;border-radius:20px;margin-top:4px}.tag-good{background:#eafaf1;color:#27ae60}.tag-mod{background:#fef9e7;color:#e67e22}.tag-bad{background:#fdedec;color:#e74c3c}.section{padding:0 14px 14px}.section h2{font-size:13px;font-weight:600;color:#636e72;margin-bottom:8px;text-transform:uppercase;letter-spacing:.05em}.status-card{background:#fff;border-radius:10px;padding:10px 14px;display:flex;justify-content:space-between;align-items:center;margin-bottom:7px;font-size:13px;box-shadow:0 1px 3px rgba(0,0,0,0.06)}.btn{display:inline-block;padding:9px 16px;border-radius:8px;color:#fff;font-size:13px;font-weight:600;text-decoration:none;margin:3px;border:none;cursor:pointer}.btn-on{background:#e74c3c}.btn-off{background:#27ae60}.btn-auto{background:#2980b9}.btn-set{background:#8e44ad}.btn-rst{background:#636e72}table{width:100%;border-collapse:collapse;background:#fff;border-radius:10px;overflow:hidden;box-shadow:0 1px 4px rgba(0,0,0,0.08);font-size:12px}th{background:#2d3436;color:#fff;padding:8px 10px;text-align:left;font-weight:500}td{padding:7px 10px;border-bottom:1px solid #f0f0f0}tr:last-child td{border-bottom:none}.safe{color:#27ae60;font-weight:700}.warning{color:#e67e22;font-weight:700}.critical{color:#e74c3c;font-weight:700}.insight-box{background:#fff;border-radius:10px;padding:14px;box-shadow:0 1px 4px rgba(0,0,0,0.08);margin-bottom:8px;font-size:13px}.insight-box h3{font-size:13px;font-weight:600;margin-bottom:8px;color:#636e72}.stat-row{display:flex;justify-content:space-between;padding:4px 0;border-bottom:1px solid #f5f6fa}.stat-row:last-child{border-bottom:none}footer{text-align:center;font-size:11px;color:#bbb;padding:14px}</style></head><body>";

  html += "<div class='header'><h1>Indoor Environment Monitor</h1><p>Device: " + String(DEVICE_ID) + " | IP: " + WiFi.localIP().toString() + " | Uptime: " + String(millis()/1000) + "s</p></div>";
  html += "<div class='alert-bar'>";
  if      (alertLevel == "SAFE")     html += "&#10003; Environment SAFE";
  else if (alertLevel == "WARNING")  html += "&#9888; WARNING &mdash; Check environment";
  else if (alertLevel == "CRITICAL") html += "&#10007; CRITICAL &mdash; Take action now!";
  html += "</div>";

  html += "<div class='grid'>";

  // Temperature
  String tTag = temperature >= TEMP_CRITICAL ? "tag-bad" : temperature >= TEMP_WARNING ? "tag-mod" : "tag-good";
  String tLbl = temperature >= TEMP_CRITICAL ? "Too Hot" : temperature >= TEMP_WARNING ? "Warm" : "Comfortable";
  html += "<div class='card'><div class='lbl'>Temperature</div><div class='val'>" + String(temperature,1) + "</div><div class='unit'>&deg;C</div><span class='tag " + tTag + "'>" + tLbl + "</span></div>";

  // Humidity
  String hTag = humidity >= HUMI_WARNING ? "tag-mod" : "tag-good";
  html += "<div class='card'><div class='lbl'>Humidity</div><div class='val'>" + String(humidity,1) + "</div><div class='unit'>%</div><span class='tag " + hTag + "'>" + (humidity >= HUMI_WARNING ? "Humid" : "Normal") + "</span></div>";

  // Air quality
  String aTag = airQuality == "Good" ? "tag-good" : airQuality == "Moderate" ? "tag-mod" : "tag-bad";
  html += "<div class='card'><div class='lbl'>Air Quality</div><div class='val'>" + String(gasRaw) + "</div><div class='unit'>raw ADC</div><span class='tag " + aTag + "'>" + airQuality + "</span></div>";

  // Light
  String lTag = lightStatus == "Normal" ? "tag-good" : "tag-mod";
  html += "<div class='card'><div class='lbl'>Light Level</div><div class='val'>" + String(ldrRaw) + "</div><div class='unit'>raw ADC</div><span class='tag " + lTag + "'>" + lightStatus + "</span></div>";

  // Sound
  String sTag = soundRaw >= SOUND_THRESHOLD ? "tag-mod" : "tag-good";
  html += "<div class='card'><div class='lbl'>Noise Level</div><div class='val'>" + String(soundRaw) + "</div><div class='unit'>raw ADC</div><span class='tag " + sTag + "'>" + (soundRaw >= SOUND_THRESHOLD ? "Loud" : "Quiet") + "</span></div>";

  // Presence
  String pTag = presenceCM < PRESENCE_CM ? "tag-mod" : "tag-good";
  html += "<div class='card'><div class='lbl'>Presence</div><div class='val'>" + String(presenceCM,0) + "</div><div class='unit'>cm</div><span class='tag " + pTag + "'>" + person + "</span></div>";

  html += "</div>";

  // System status
  html += "<div class='section'><h2>System Status</h2>";
  html += "<div class='status-card'><span>Fan (Relay)</span><span class='tag " + String(relayActive ? "tag-bad":"tag-good") + "'>" + String(relayActive ? "ON":"OFF") + "</span></div>";
  html += "<div class='status-card'><span>Fan Mode</span><span>" + String(fanManual ? "Manual":"Auto") + "</span></div>";
  html += "<div class='status-card'><span>Buzzer</span><span>" + String(BUZZER_ENABLED ? "Enabled":"Disabled") + "</span></div>";
  html += "<div class='status-card'><span>WiFi</span><span>" + WiFi.SSID() + "</span></div>";
  html += "<div class='status-card'><span>Flask Upload</span><span>" + String(flaskOK ? "Connected":"Offline") + "</span></div>";
  html += "</div>";

  // Controls
  html += "<div class='section'><h2>Fan Control</h2>";
  html += "<a href='/fan/on' class='btn btn-on'>Fan ON</a>";
  html += "<a href='/fan/off' class='btn btn-off'>Fan OFF</a>";
  html += "<a href='/fan/auto' class='btn btn-auto'>Auto Mode</a>";
  html += "<a href='/settings' class='btn btn-set'>Settings</a>";
  html += "<a href='/reset-wifi' class='btn btn-rst'>Reset WiFi</a>";
  html += "</div>";

  // Analysis
  html += "<div class='section'><h2>Insight &amp; Analysis</h2>";
  html += "<div class='insight-box'><h3>Temperature</h3>";
  html += "<div class='stat-row'><span>Average</span><span>" + (tempN>0?String(tempSum/tempN,1)+" &deg;C":"--") + "</span></div>";
  html += "<div class='stat-row'><span>Highest</span><span>" + (tempN>0?String(tempMax,1)+" &deg;C":"--") + "</span></div>";
  html += "<div class='stat-row'><span>Lowest</span><span>" + (tempN>0?String(tempMin,1)+" &deg;C":"--") + "</span></div>";
  html += "<div class='stat-row'><span>Status</span><span class='" + String(temperature>=TEMP_CRITICAL?"critical":temperature>=TEMP_WARNING?"warning":"safe") + "'>";
  if (temperature>=TEMP_CRITICAL) html+="Hot &mdash; improve ventilation";
  else if (temperature>=TEMP_WARNING) html+="Warm &mdash; consider fan";
  else html+="Comfortable";
  html += "</span></div></div>";

  html += "<div class='insight-box'><h3>Air Quality</h3>";
  html += "<div class='stat-row'><span>Reading</span><span>" + String(gasRaw) + " ADC</span></div>";
  html += "<div class='stat-row'><span>Status</span><span class='" + String(airQuality=="Good"?"safe":airQuality=="Moderate"?"warning":"critical") + "'>" + airQuality + "</span></div>";
  html += "<div class='stat-row'><span>Recommendation</span><span>";
  if (airQuality=="Dangerous") html+="Open windows immediately!";
  else if (airQuality=="Moderate") html+="Improve ventilation";
  else html+="Air quality is good";
  html += "</span></div></div>";

  html += "<div class='insight-box'><h3>Event Summary</h3>";
  html += "<div class='stat-row'><span>Warning events</span><span class='warning'>" + String(warnCount) + "</span></div>";
  html += "<div class='stat-row'><span>Critical events</span><span class='critical'>" + String(critCount) + "</span></div>";
  html += "<div class='stat-row'><span>Total readings</span><span>" + String(tempN) + "</span></div>";
  html += "<div class='stat-row'><span>Overall</span><span class='" + String(critCount>0?"critical":warnCount>0?"warning":"safe") + "'>";
  if (critCount>0) html+="Needs attention";
  else if (warnCount>0) html+="Monitor closely";
  else html+="All good";
  html += "</span></div></div></div>";

  // History
  html += "<div class='section'><h2>Recent Readings</h2><table><tr><th>#</th><th>Temp</th><th>Humi</th><th>Gas</th><th>Light</th><th>Alert</th></tr>";
  int shown = 0;
  for (int i = logCount-1; i >= 0 && shown < 10; i--, shown++) {
    int idx = i % 20;
    String cls = dataLog[idx].alert=="CRITICAL"?"critical":dataLog[idx].alert=="WARNING"?"warning":"safe";
    html += "<tr><td>" + String(shown+1) + "</td><td>" + String(dataLog[idx].temp,1) + "&deg;C</td><td>" + String(dataLog[idx].humi,1) + "%</td><td>" + String(dataLog[idx].gas) + "</td><td>" + String(dataLog[idx].ldr) + "</td><td class='" + cls + "'>" + dataLog[idx].alert + "</td></tr>";
  }
  html += "</table></div>";
  html += "<footer>EnvMonitor &copy; 2025 | STTHK3113 | UUM | " + String(DEVICE_ID) + "</footer></body></html>";
  server.send(200, "text/html", html);
}

// ============================================================
//  API ENDPOINTS
// ============================================================
void handleAPILatest() {
  String json = "{";
  json += "\"device_id\":\"" + String(DEVICE_ID) + "\",";
  json += "\"temperature\":"    + String(temperature,1) + ",";
  json += "\"humidity\":"       + String(humidity,1)    + ",";
  json += "\"gas_raw\":"        + String(gasRaw)        + ",";
  json += "\"air_quality\":\""  + airQuality            + "\",";
  json += "\"ldr_raw\":"        + String(ldrRaw)        + ",";
  json += "\"light_status\":\"" + lightStatus           + "\",";
  json += "\"sound_raw\":"      + String(soundRaw)      + ",";
  json += "\"presence_cm\":"    + String(presenceCM,1)  + ",";
  json += "\"alert_level\":\""  + alertLevel            + "\",";
  json += "\"relay_active\":"   + String(relayActive?"true":"false") + ",";
  json += "\"fan_mode\":\""     + String(fanManual?"manual":"auto") + "\",";
  json += "\"wifi_ssid\":\""    + WiFi.SSID()           + "\",";
  json += "\"uptime\":"         + String(millis()/1000);
  json += "}";
  server.send(200, "application/json", json);
}

void handleAPIHistory() {
  String json = "[";
  bool first = true;
  for (int i = 0; i < min(logCount,20); i++) {
    int idx = i % 20;
    if (!first) json += ",";
    json += "{\"temp\":" + String(dataLog[idx].temp,1) + ",\"humi\":" + String(dataLog[idx].humi,1) + ",\"gas\":" + String(dataLog[idx].gas) + ",\"ldr\":" + String(dataLog[idx].ldr) + ",\"sound\":" + String(dataLog[idx].sound) + ",\"alert\":\"" + dataLog[idx].alert + "\"}";
    first = false;
  }
  json += "]";
  server.send(200, "application/json", json);
}

void handleAPIAnalysis() {
  String json = "{";
  json += "\"avg_temp\":"    + String(tempN>0?tempSum/tempN:0,1) + ",";
  json += "\"max_temp\":"    + String(tempMax,1) + ",";
  json += "\"min_temp\":"    + String(tempMin,1) + ",";
  json += "\"avg_humi\":"    + String(humiN>0?humiSum/humiN:0,1) + ",";
  json += "\"warn_count\":"  + String(warnCount) + ",";
  json += "\"crit_count\":"  + String(critCount) + ",";
  json += "\"total_reads\":" + String(tempN);
  json += "}";
  server.send(200, "application/json", json);
}

void handleFanOn()   { fanManual=true;  relayActive=true;  digitalWrite(RELAY_PIN,LOW);  server.sendHeader("Location","/"); server.send(303); }
void handleFanOff()  { fanManual=true;  relayActive=false; digitalWrite(RELAY_PIN,HIGH); server.sendHeader("Location","/"); server.send(303); }
void handleFanAuto() { fanManual=false; server.sendHeader("Location","/"); server.send(303); }

void handleResetWifi() {
  server.send(200, "text/html", "<html><body><h2>WiFi credentials cleared. Restarting...</h2></body></html>");
  delay(1000);
  WiFiManager wm;
  wm.resetSettings();
  ESP.restart();
}

// ============================================================
//  SETTINGS
// ============================================================
void handleSettingsPage() {
  String html = "<!DOCTYPE html><html><head><meta charset='UTF-8'><meta name='viewport' content='width=device-width,initial-scale=1'><title>Settings</title><style>*{box-sizing:border-box;margin:0;padding:0}body{font-family:Arial,sans-serif;background:#f5f6fa;padding:16px}.card{background:#fff;border-radius:12px;padding:18px;max-width:440px;margin:0 auto;box-shadow:0 1px 4px rgba(0,0,0,0.08)}h2{font-size:16px;font-weight:600;margin-bottom:14px;color:#2d3436}h3{font-size:13px;font-weight:600;color:#636e72;margin:14px 0 8px;text-transform:uppercase;letter-spacing:.05em}label{font-size:13px;color:#636e72;display:block;margin-top:10px}input,select{width:100%;padding:8px 10px;border:1px solid #dfe6e9;border-radius:6px;font-size:14px;margin-top:4px}.btn{display:block;width:100%;padding:12px;background:#8e44ad;color:#fff;border:none;border-radius:8px;font-size:15px;cursor:pointer;margin-top:16px;font-weight:600}.back{display:block;text-align:center;margin-top:10px;color:#999;font-size:13px;text-decoration:none}</style></head><body><div class='card'><h2>Threshold Settings</h2><form method='POST' action='/settings'><h3>Temperature</h3><label>Warning (&deg;C)</label><input type='number' name='temp_warn' value='" + String(TEMP_WARNING,1) + "' step='0.5'><label>Critical (&deg;C)</label><input type='number' name='temp_crit' value='" + String(TEMP_CRITICAL,1) + "' step='0.5'><h3>Humidity</h3><label>Warning (%)</label><input type='number' name='humi_warn' value='" + String(HUMI_WARNING) + "'><h3>Air Quality</h3><label>Warning ADC</label><input type='number' name='gas_warn' value='" + String(GAS_WARNING) + "'><label>Critical ADC</label><input type='number' name='gas_crit' value='" + String(GAS_CRITICAL) + "'><h3>Other</h3><label>Noise threshold</label><input type='number' name='sound_thr' value='" + String(SOUND_THRESHOLD) + "'><label>Presence distance (cm)</label><input type='number' name='presence_cm' value='" + String(PRESENCE_CM) + "'><label>Buzzer</label><select name='buzzer'><option value='1'" + String(BUZZER_ENABLED?" selected":"") + ">Enabled</option><option value='0'" + String(!BUZZER_ENABLED?" selected":"") + ">Disabled</option></select><button class='btn' type='submit'>Save Settings</button></form><a class='back' href='/'>Back to Dashboard</a></div></body></html>";
  server.send(200, "text/html", html);
}

void handleSettingsSave() {
  if (server.hasArg("temp_warn"))   TEMP_WARNING    = server.arg("temp_warn").toFloat();
  if (server.hasArg("temp_crit"))   TEMP_CRITICAL   = server.arg("temp_crit").toFloat();
  if (server.hasArg("humi_warn"))   HUMI_WARNING    = server.arg("humi_warn").toInt();
  if (server.hasArg("gas_warn"))    GAS_WARNING     = server.arg("gas_warn").toInt();
  if (server.hasArg("gas_crit"))    GAS_CRITICAL    = server.arg("gas_crit").toInt();
  if (server.hasArg("sound_thr"))   SOUND_THRESHOLD = server.arg("sound_thr").toInt();
  if (server.hasArg("presence_cm")) PRESENCE_CM     = server.arg("presence_cm").toInt();
  if (server.hasArg("buzzer"))      BUZZER_ENABLED  = server.arg("buzzer").toInt();
  saveSettings();
  server.sendHeader("Location", "/");
  server.send(303);
}

void loadSettings() {
  prefs.begin("envmonitor", false);
  TEMP_WARNING    = prefs.getFloat("temp_warn",  30.0);
  TEMP_CRITICAL   = prefs.getFloat("temp_crit",  35.0);
  HUMI_WARNING    = prefs.getInt("humi_warn",    70);
  GAS_WARNING     = prefs.getInt("gas_warn",     1000);
  GAS_CRITICAL    = prefs.getInt("gas_crit",     2500);
  LIGHT_LOW       = prefs.getInt("light_low",    500);
  LIGHT_HIGH      = prefs.getInt("light_high",   3500);
  SOUND_THRESHOLD = prefs.getInt("sound_thr",    300);
  PRESENCE_CM     = prefs.getInt("presence_cm",  100);
  BUZZER_ENABLED  = prefs.getBool("buzzer",      true);
  prefs.end();
}

void saveSettings() {
  prefs.begin("envmonitor", false);
  prefs.putFloat("temp_warn",  TEMP_WARNING);
  prefs.putFloat("temp_crit",  TEMP_CRITICAL);
  prefs.putInt("humi_warn",    HUMI_WARNING);
  prefs.putInt("gas_warn",     GAS_WARNING);
  prefs.putInt("gas_crit",     GAS_CRITICAL);
  prefs.putInt("light_low",    LIGHT_LOW);
  prefs.putInt("light_high",   LIGHT_HIGH);
  prefs.putInt("sound_thr",    SOUND_THRESHOLD);
  prefs.putInt("presence_cm",  PRESENCE_CM);
  prefs.putBool("buzzer",      BUZZER_ENABLED);
  prefs.end();
  Serial.println("Settings saved.");
}

// ============================================================
//  OLED
// ============================================================
void initOLED() {
  if (!display.begin(SSD1306_SWITCHCAPVCC, 0x3C)) {
    Serial.println("OLED not found!"); return;
  }
  display.clearDisplay();
  display.setTextColor(SSD1306_WHITE);
  display.setTextSize(2);
  display.setCursor(5, 10);
  display.println("EnvMonitor");
  display.setTextSize(1);
  display.setCursor(20, 48);
  display.println("Initialising...");
  display.display();
  delay(2000);
}

void updateOLED() {
  display.clearDisplay();
  display.setTextColor(SSD1306_WHITE);

  if (oledPage == 0) {
    display.setTextSize(1); display.setCursor(0,0); display.println("=  ALERT STATUS  =");
    display.drawLine(0,10,127,10,SSD1306_WHITE);
    display.setTextSize(2); display.setCursor(0,18);
    if      (alertLevel=="CRITICAL") display.println("CRITICAL!");
    else if (alertLevel=="WARNING")  display.println("WARNING");
    else                             display.println("  SAFE");
    display.setTextSize(1); display.setCursor(0,50);
    display.print("Fan:"); display.print(relayActive?"ON":"OFF");
    display.print(" Flask:"); display.print(flaskOK?"OK":"--");

  } else if (oledPage == 1) {
    display.setTextSize(1); display.setCursor(0,0); display.println("= TEMP & HUMIDITY =");
    display.drawLine(0,10,127,10,SSD1306_WHITE);
    display.setTextSize(2); display.setCursor(0,16);
    display.print(temperature,1); display.println(" C");
    display.print(humidity,1);    display.println(" %");

  } else if (oledPage == 2) {
    display.setTextSize(1); display.setCursor(0,0); display.println("=  AIR & LIGHT  =");
    display.drawLine(0,10,127,10,SSD1306_WHITE);
    display.setCursor(0,14);
    display.print("Air  : "); display.println(airQuality);
    display.print("Gas  : "); display.println(gasRaw);
    display.print("Light: "); display.println(lightStatus);
    display.print("LDR  : "); display.println(ldrRaw);
    display.print("Sound: "); display.println(soundRaw);

  } else {
    display.setTextSize(1); display.setCursor(0,0); display.println("=  WIFI STATUS  =");
    display.drawLine(0,10,127,10,SSD1306_WHITE);
    display.setCursor(0,14);
    display.print("SSID: "); display.println(WiFi.SSID());
    display.print("IP  : "); display.println(WiFi.localIP().toString());
    display.print("Flask: "); display.println(flaskOK?"Connected":"Offline");
  }
  display.display();
}

// ============================================================
//  SERIAL DEBUG
// ============================================================
void printSerial() {
  Serial.println("----------------------------------------");
  Serial.println("Alert    : " + alertLevel);
  Serial.print("Temp     : "); Serial.print(temperature,1); Serial.println(" C");
  Serial.print("Humidity : "); Serial.print(humidity,1);    Serial.println(" %");
  Serial.print("Gas      : "); Serial.print(gasRaw); Serial.println(" (" + airQuality + ")");
  Serial.print("LDR      : "); Serial.print(ldrRaw); Serial.println(" (" + lightStatus + ")");
  Serial.print("Sound    : "); Serial.println(soundRaw);
  Serial.print("Presence : "); Serial.print(presenceCM,1); Serial.println(" cm");
  Serial.print("Fan      : "); Serial.println(relayActive?"ON":"OFF");
  Serial.print("Flask    : "); Serial.println(flaskOK?"OK":"Offline");
  Serial.print("WiFi     : "); Serial.println(WiFi.SSID());
  Serial.print("IP       : "); Serial.println(WiFi.localIP().toString());
  Serial.println("----------------------------------------");
}
