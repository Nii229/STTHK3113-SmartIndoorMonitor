-- ============================================================
--  EnvMonitor Database Schema
--  Course  : STTHK3113 Sensor Based System
--  Student : Nur Fatini Binti Mahamad Razali (301193)
--  Database: SQLite (envmonitor.db)
-- ============================================================

-- Drop tables if they exist (for clean reset)
DROP TABLE IF EXISTS sensor_data;
DROP TABLE IF EXISTS device_settings;

-- ============================================================
--  TABLE 1: sensor_data
--  Stores every sensor reading from ESP32
-- ============================================================
CREATE TABLE IF NOT EXISTS sensor_data (
    id           INTEGER PRIMARY KEY AUTOINCREMENT,
    device_id    TEXT    NOT NULL,
    temperature  REAL,
    humidity     REAL,
    gas_raw      INTEGER,
    air_quality  TEXT,
    ldr_raw      INTEGER,
    light_status TEXT,
    sound_raw    INTEGER,
    presence_cm  REAL,
    alert_level  TEXT,
    relay_status INTEGER DEFAULT 0,
    created_at   TEXT    NOT NULL
);

-- ============================================================
--  TABLE 2: device_settings
--  Stores device configuration and thresholds
-- ============================================================
CREATE TABLE IF NOT EXISTS device_settings (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    device_id       TEXT    NOT NULL,
    wifi_status     TEXT    DEFAULT 'connected',
    threshold_temp  REAL    DEFAULT 30.0,
    threshold_gas   INTEGER DEFAULT 1000,
    threshold_humi  INTEGER DEFAULT 70,
    threshold_sound INTEGER DEFAULT 300,
    upload_interval INTEGER DEFAULT 10,
    actuator_status INTEGER DEFAULT 0,
    updated_at      TEXT    NOT NULL
);

-- ============================================================
--  DEFAULT SETTINGS for ESP32_ENV_01
-- ============================================================
INSERT INTO device_settings (
    device_id, wifi_status, threshold_temp, threshold_gas,
    threshold_humi, threshold_sound, upload_interval,
    actuator_status, updated_at
) VALUES (
    'ESP32_ENV_01', 'connected', 30.0, 1000,
    70, 300, 10, 0,
    datetime('now')
);

-- ============================================================
--  SAMPLE QUERIES (for reference / report)
-- ============================================================

-- Get latest 20 readings
-- SELECT * FROM sensor_data ORDER BY id DESC LIMIT 20;

-- Get average temperature
-- SELECT ROUND(AVG(temperature), 2) AS avg_temp FROM sensor_data;

-- Count alert events
-- SELECT alert_level, COUNT(*) as count
-- FROM sensor_data GROUP BY alert_level;

-- Get hourly trend
-- SELECT strftime('%H:00', created_at) AS hour,
--        ROUND(AVG(temperature), 1) AS avg_temp,
--        COUNT(*) AS readings
-- FROM sensor_data
-- GROUP BY strftime('%H', created_at)
-- ORDER BY hour;
