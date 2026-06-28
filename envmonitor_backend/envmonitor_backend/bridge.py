# ============================================================
#  EnvMonitor Bridge Script
#  Fetches real sensor data from ESP32 API every 10 seconds
#  and saves it to Flask/SQLite database
#
#  Usage:
#  1. Make sure Flask is running: python3 app.py
#  2. Run this script: python3 bridge.py
#  3. Watch records appear at http://localhost:5000
#
#  Course  : STTHK3113 Sensor Based System
#  Student : Nur Fatini Binti Mahamad Razali (301193)
# ============================================================

import requests
import time
from datetime import datetime

# ── Configuration ──────────────────────────────────────────
ESP32_IP   = "http://172.20.10.5"          # ESP32 IP on hotspot
FLASK_URL  = "http://172.20.10.100:5000/api/sensor"  # Flask endpoint
INTERVAL   = 10                             # seconds between saves
TIMEOUT    = 5                              # request timeout seconds
# ───────────────────────────────────────────────────────────

def get_esp32_data():
    """Fetch latest sensor data from ESP32."""
    try:
        res = requests.get(f"{ESP32_IP}/api/latest", timeout=TIMEOUT)
        if res.status_code == 200:
            return res.json()
        else:
            print(f"  ⚠️  ESP32 returned HTTP {res.status_code}")
            return None
    except requests.exceptions.ConnectionError:
        print(f"  ⚠️  Cannot reach ESP32 at {ESP32_IP}")
        print(f"       Make sure phone/Android is on same hotspot")
        return None
    except requests.exceptions.Timeout:
        print(f"  ⚠️  ESP32 request timed out")
        return None
    except Exception as e:
        print(f"  ⚠️  ESP32 error: {e}")
        return None


def save_to_flask(data):
    """Forward sensor data to Flask/SQLite."""
    try:
        # Map ESP32 API fields to Flask API fields
        payload = {
            "device_id":    data.get("device_id",    "ESP32_ENV_01"),
            "temperature":  data.get("temperature",  0),
            "humidity":     data.get("humidity",     0),
            "gas_raw":      data.get("gas_raw",      0),
            "air_quality":  data.get("air_quality",  "Unknown"),
            "ldr_raw":      data.get("ldr_raw",      0),
            "light_status": data.get("light_status", "Unknown"),
            "sound_raw":    data.get("sound_raw",    0),
            "presence_cm":  data.get("presence_cm",  999),
            "alert_level":  data.get("alert_level",  "SAFE"),
            "relay_active": data.get("relay_active", False),
        }

        res = requests.post(FLASK_URL, json=payload, timeout=TIMEOUT)
        if res.status_code == 200:
            record = res.json()
            return record.get("id", "?")
        else:
            print(f"  ⚠️  Flask returned HTTP {res.status_code}")
            return None
    except requests.exceptions.ConnectionError:
        print(f"  ⚠️  Cannot reach Flask at {FLASK_URL}")
        print(f"       Make sure Flask is running: python3 app.py")
        return None
    except Exception as e:
        print(f"  ⚠️  Flask error: {e}")
        return None


def alert_icon(level):
    if level == "CRITICAL": return "🔴"
    if level == "WARNING":  return "🟡"
    return "🟢"


def print_header():
    print("=" * 60)
    print("  EnvMonitor Bridge Script")
    print("=" * 60)
    print(f"  ESP32 : {ESP32_IP}/api/latest")
    print(f"  Flask : {FLASK_URL}")
    print(f"  Interval : every {INTERVAL} seconds")
    print("=" * 60)
    print("  Press Ctrl+C to stop")
    print("=" * 60)
    print()


def main():
    print_header()

    record_count = 0
    error_count  = 0

    while True:
        now = datetime.now().strftime("%H:%M:%S")
        print(f"[{now}] Fetching from ESP32...", end=" ", flush=True)

        # Step 1: Get data from ESP32
        data = get_esp32_data()

        if data is None:
            error_count += 1
            print(f"Failed (errors: {error_count})")
            print(f"         Retrying in {INTERVAL}s...")
            time.sleep(INTERVAL)
            continue

        alert = data.get("alert_level", "SAFE")
        temp  = data.get("temperature", 0)
        humi  = data.get("humidity",    0)
        gas   = data.get("gas_raw",     0)
        print(f"Got data {alert_icon(alert)}")

        # Step 2: Save to Flask
        print(f"         Saving to database...", end=" ", flush=True)
        record_id = save_to_flask(data)

        if record_id:
            record_count += 1
            print(f"✅ Record #{record_id} saved!")
            print(f"         Alert:{alert} | Temp:{temp}°C | Humi:{humi}% | Gas:{gas}")
        else:
            error_count += 1
            print(f"❌ Save failed (errors: {error_count})")

        print()
        time.sleep(INTERVAL)


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        print("\n\nBridge stopped. Goodbye!")
