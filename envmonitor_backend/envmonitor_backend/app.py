# ============================================================
#  SMART INDOOR ENVIRONMENT MONITOR — Flask Backend
#  Course  : STTHK3113 Sensor Based System
#  Student : Nur Fatini Binti Mahamad Razali (301193)
#  Run     : python3 app.py
#  Access  : http://localhost:5000  (from Mac browser)
#            http://<your-mac-ip>:5000  (from ESP32)
# ============================================================

from flask import Flask, request, jsonify, render_template_string
from flask_cors import CORS
import sqlite3
import os
from datetime import datetime

app = Flask(__name__)
CORS(app)  # allow ESP32 and Flutter to connect

DB_PATH = 'envmonitor.db'

# ============================================================
#  DATABASE SETUP
# ============================================================
def init_db():
    conn = sqlite3.connect(DB_PATH)
    c = conn.cursor()

    # Table 1: sensor readings
    c.execute('''
        CREATE TABLE IF NOT EXISTS sensor_data (
            id          INTEGER PRIMARY KEY AUTOINCREMENT,
            device_id   TEXT    NOT NULL,
            temperature REAL,
            humidity    REAL,
            gas_raw     INTEGER,
            air_quality TEXT,
            ldr_raw     INTEGER,
            light_status TEXT,
            sound_raw   INTEGER,
            presence_cm REAL,
            alert_level TEXT,
            relay_status INTEGER DEFAULT 0,
            created_at  TEXT    NOT NULL
        )
    ''')

    # Table 2: device settings
    c.execute('''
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
        )
    ''')

    # Insert default settings if not exists
    c.execute('SELECT COUNT(*) FROM device_settings WHERE device_id = ?', ('ESP32_ENV_01',))
    if c.fetchone()[0] == 0:
        c.execute('''
            INSERT INTO device_settings
            (device_id, wifi_status, threshold_temp, threshold_gas,
             threshold_humi, threshold_sound, upload_interval,
             actuator_status, updated_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        ''', ('ESP32_ENV_01', 'connected', 30.0, 1000, 70, 300, 10, 0,
              datetime.now().strftime('%Y-%m-%d %H:%M:%S')))

    conn.commit()
    conn.close()
    print("Database initialised: " + DB_PATH)

def get_db():
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row  # allows dict-like access
    return conn

# ============================================================
#  ROUTES — ESP32 DATA INGESTION
# ============================================================

# POST /api/sensor — ESP32 sends data here
@app.route('/api/sensor', methods=['POST'])
def receive_sensor():
    try:
        data = request.get_json(force=True)
        if not data:
            return jsonify({'error': 'No JSON received'}), 400

        conn = get_db()
        c = conn.cursor()
        c.execute('''
            INSERT INTO sensor_data
            (device_id, temperature, humidity, gas_raw, air_quality,
             ldr_raw, light_status, sound_raw, presence_cm,
             alert_level, relay_status, created_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ''', (
            data.get('device_id',   'ESP32_ENV_01'),
            data.get('temperature', 0),
            data.get('humidity',    0),
            data.get('gas_raw',     0),
            data.get('air_quality', 'Unknown'),
            data.get('ldr_raw',     0),
            data.get('light_status','Unknown'),
            data.get('sound_raw',   0),
            data.get('presence_cm', 999),
            data.get('alert_level', 'SAFE'),
            1 if data.get('relay_active', False) else 0,
            datetime.now().strftime('%Y-%m-%d %H:%M:%S')
        ))
        conn.commit()
        record_id = c.lastrowid
        conn.close()

        return jsonify({
            'status': 'ok',
            'id': record_id,
            'message': 'Data saved successfully'
        }), 200

    except Exception as e:
        return jsonify({'error': str(e)}), 500


# ============================================================
#  ROUTES — DATA RETRIEVAL
# ============================================================

# GET /api/records — latest 50 records
@app.route('/api/records', methods=['GET'])
def get_records():
    conn = get_db()
    rows = conn.execute('''
        SELECT * FROM sensor_data
        ORDER BY id DESC LIMIT 50
    ''').fetchall()
    conn.close()
    return jsonify([dict(r) for r in rows])


# GET /api/records/latest — single latest record
@app.route('/api/records/latest', methods=['GET'])
def get_latest():
    conn = get_db()
    row = conn.execute('''
        SELECT * FROM sensor_data
        ORDER BY id DESC LIMIT 1
    ''').fetchone()
    conn.close()
    if row:
        return jsonify(dict(row))
    return jsonify({'error': 'No data yet'}), 404


# GET /api/analysis — computed stats
@app.route('/api/analysis', methods=['GET'])
def get_analysis():
    conn = get_db()
    c = conn.cursor()

    # Basic stats
    stats = c.execute('''
        SELECT
            COUNT(*)           AS total_records,
            ROUND(AVG(temperature), 2) AS avg_temp,
            ROUND(MAX(temperature), 2) AS max_temp,
            ROUND(MIN(temperature), 2) AS min_temp,
            ROUND(AVG(humidity),    2) AS avg_humi,
            ROUND(MAX(humidity),    2) AS max_humi,
            ROUND(MIN(gas_raw),     2) AS min_gas,
            ROUND(MAX(gas_raw),     2) AS max_gas,
            ROUND(AVG(gas_raw),     2) AS avg_gas
        FROM sensor_data
        WHERE device_id = 'ESP32_ENV_01'
    ''').fetchone()

    # Alert counts
    alerts = c.execute('''
        SELECT alert_level, COUNT(*) as count
        FROM sensor_data
        WHERE device_id = 'ESP32_ENV_01'
        GROUP BY alert_level
    ''').fetchall()

    alert_counts = {row['alert_level']: row['count'] for row in alerts}

    # Hourly trend (last 24 hours)
    hourly = c.execute('''
        SELECT
            strftime('%H:00', created_at) AS hour,
            ROUND(AVG(temperature), 1)    AS avg_temp,
            ROUND(AVG(humidity),    1)    AS avg_humi,
            ROUND(AVG(gas_raw),     0)    AS avg_gas,
            COUNT(*)                      AS readings
        FROM sensor_data
        WHERE device_id = 'ESP32_ENV_01'
          AND created_at >= datetime('now', '-24 hours')
        GROUP BY strftime('%H', created_at)
        ORDER BY hour
    ''').fetchall()

    conn.close()

    return jsonify({
        'total_records': stats['total_records'],
        'temperature': {
            'avg': stats['avg_temp'],
            'max': stats['max_temp'],
            'min': stats['min_temp'],
        },
        'humidity': {
            'avg': stats['avg_humi'],
            'max': stats['max_humi'],
        },
        'gas': {
            'avg': stats['avg_gas'],
            'min': stats['min_gas'],
            'max': stats['max_gas'],
        },
        'alert_counts': {
            'SAFE':     alert_counts.get('SAFE',     0),
            'WARNING':  alert_counts.get('WARNING',  0),
            'CRITICAL': alert_counts.get('CRITICAL', 0),
        },
        'hourly_trend': [dict(r) for r in hourly],
    })


# GET /api/settings — device settings
@app.route('/api/settings', methods=['GET'])
def get_settings():
    conn = get_db()
    row = conn.execute('''
        SELECT * FROM device_settings
        WHERE device_id = 'ESP32_ENV_01'
        ORDER BY id DESC LIMIT 1
    ''').fetchone()
    conn.close()
    if row:
        return jsonify(dict(row))
    return jsonify({'error': 'No settings found'}), 404


# POST /api/settings — update settings
@app.route('/api/settings', methods=['POST'])
def update_settings():
    data = request.get_json(force=True)
    conn = get_db()
    conn.execute('''
        UPDATE device_settings SET
            threshold_temp  = ?,
            threshold_gas   = ?,
            threshold_humi  = ?,
            threshold_sound = ?,
            upload_interval = ?,
            actuator_status = ?,
            updated_at      = ?
        WHERE device_id = 'ESP32_ENV_01'
    ''', (
        data.get('threshold_temp',  30.0),
        data.get('threshold_gas',   1000),
        data.get('threshold_humi',  70),
        data.get('threshold_sound', 300),
        data.get('upload_interval', 10),
        data.get('actuator_status', 0),
        datetime.now().strftime('%Y-%m-%d %H:%M:%S')
    ))
    conn.commit()
    conn.close()
    return jsonify({'status': 'ok', 'message': 'Settings updated'})


# ============================================================
#  SIMPLE WEB UI — view database from Mac browser
# ============================================================
@app.route('/', methods=['GET'])
def dashboard():
    conn = get_db()
    rows = conn.execute('''
        SELECT * FROM sensor_data
        ORDER BY id DESC LIMIT 20
    ''').fetchall()
    total = conn.execute('SELECT COUNT(*) FROM sensor_data').fetchone()[0]
    conn.close()

    rows_html = ''
    for r in rows:
        alert_color = '#27ae60'
        if r['alert_level'] == 'WARNING':  alert_color = '#e67e22'
        if r['alert_level'] == 'CRITICAL': alert_color = '#e74c3c'
        rows_html += f'''
        <tr>
          <td>{r["id"]}</td>
          <td>{r["device_id"]}</td>
          <td>{r["temperature"]}°C</td>
          <td>{r["humidity"]}%</td>
          <td>{r["gas_raw"]}</td>
          <td>{r["air_quality"]}</td>
          <td>{r["ldr_raw"]}</td>
          <td>{r["sound_raw"]}</td>
          <td>{r["presence_cm"]}cm</td>
          <td style="color:{alert_color};font-weight:bold">{r["alert_level"]}</td>
          <td>{"ON" if r["relay_status"] else "OFF"}</td>
          <td>{r["created_at"]}</td>
        </tr>'''

    html = f'''<!DOCTYPE html>
<html><head>
<meta charset="UTF-8">
<title>EnvMonitor Database</title>
<style>
  body{{font-family:Arial,sans-serif;background:#f5f6fa;margin:0;padding:20px}}
  h1{{color:#2d3436;font-size:20px}}
  .stats{{display:flex;gap:12px;margin:16px 0}}
  .stat{{background:#fff;border-radius:10px;padding:14px 18px;
         box-shadow:0 1px 4px rgba(0,0,0,0.08);min-width:120px}}
  .stat .num{{font-size:24px;font-weight:bold;color:#2d3436}}
  .stat .lbl{{font-size:12px;color:#999;margin-top:4px}}
  .table-wrap{{overflow-x:auto}}
  table{{width:100%;border-collapse:collapse;background:#fff;
         border-radius:10px;overflow:hidden;
         box-shadow:0 1px 4px rgba(0,0,0,0.08);font-size:12px}}
  th{{background:#2d3436;color:#fff;padding:10px 12px;text-align:left}}
  td{{padding:8px 12px;border-bottom:1px solid #f0f0f0}}
  tr:last-child td{{border-bottom:none}}
  tr:hover td{{background:#fafafa}}
  .badge{{display:inline-block;padding:3px 10px;border-radius:20px;
          font-size:11px;font-weight:bold}}
  footer{{text-align:center;color:#bbb;font-size:12px;margin-top:20px}}
  .refresh{{background:#2d3436;color:#fff;border:none;padding:8px 16px;
            border-radius:8px;cursor:pointer;font-size:13px;margin-left:10px}}
</style>
<meta http-equiv="refresh" content="10">
</head><body>
<h1>EnvMonitor — Database Viewer
  <button class="refresh" onclick="location.reload()">Refresh</button>
</h1>
<div class="stats">
  <div class="stat"><div class="num">{total}</div><div class="lbl">Total Records</div></div>
  <div class="stat"><div class="num" style="color:#27ae60">API</div><div class="lbl">Status: Running</div></div>
  <div class="stat"><div class="num">SQLite</div><div class="lbl">Database</div></div>
  <div class="stat"><div class="num">:5000</div><div class="lbl">Port</div></div>
</div>
<p style="color:#999;font-size:13px">
  POST endpoint: <code>http://&lt;your-mac-ip&gt;:5000/api/sensor</code>
  &nbsp;|&nbsp; Auto-refresh: 10s
</p>
<div class="table-wrap">
<table>
  <tr>
    <th>ID</th><th>Device</th><th>Temp</th><th>Humi</th>
    <th>Gas</th><th>Air</th><th>Light</th><th>Sound</th>
    <th>Presence</th><th>Alert</th><th>Relay</th><th>Timestamp</th>
  </tr>
  {rows_html}
</table>
</div>
<footer>EnvMonitor &copy; 2025 | STTHK3113 | UUM</footer>
</body></html>'''

    return html


# ============================================================
#  START SERVER
# ============================================================
if __name__ == '__main__':
    init_db()
    print("=" * 50)
    print("  EnvMonitor Flask Backend")
    print("=" * 50)
    print(f"  Database : {os.path.abspath(DB_PATH)}")
    print(f"  Local UI : http://localhost:5000")
    print(f"  API POST : http://<your-mac-ip>:5000/api/sensor")
    print("=" * 50)
    print("  Find your Mac IP:")
    print("  System Settings → WiFi → Details → IP Address")
    print("=" * 50)
    app.run(host='0.0.0.0', port=5000, debug=True)
