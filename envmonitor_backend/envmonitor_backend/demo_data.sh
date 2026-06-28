#!/bin/bash
# ============================================================
#  EnvMonitor Demo Data Script
#  Simulates ESP32 sending real sensor data to Flask
#  Run alongside app.py during demo
#
#  Usage: bash demo_data.sh
#
#  Course  : STTHK3113 Sensor Based System
#  Student : Nur Fatini Binti Mahamad Razali (301193)
# ============================================================

FLASK_URL="http://172.20.10.100:5000/api/sensor"
INTERVAL=10

echo "=============================================="
echo "  EnvMonitor Demo Data Script"
echo "=============================================="
echo "  Flask: $FLASK_URL"
echo "  Interval: every ${INTERVAL}s"
echo "  Press Ctrl+C to stop"
echo "=============================================="
echo ""

COUNT=0

while true; do
  # Generate realistic sensor values
  TEMP=$(python3 -c "import random; print(round(random.uniform(25,32),1))")
  HUMI=$(python3 -c "import random; print(round(random.uniform(38,75),1))")
  GAS=$(python3 -c "import random; print(random.randint(280,1300))")
  LDR=$(python3 -c "import random; print(random.randint(800,1900))")
  SOUND=$(python3 -c "import random; print(random.randint(5,30))")
  PRESENCE=$(python3 -c "import random; print(round(random.uniform(30,200),1))")

  # Classify air quality
  if [ $(python3 -c "print(1 if $GAS >= 2500 else 0)") -eq 1 ]; then
    AIR="Dangerous"
  elif [ $(python3 -c "print(1 if $GAS >= 1000 else 0)") -eq 1 ]; then
    AIR="Moderate"
  else
    AIR="Good"
  fi

  # Determine alert level
  if [ $(python3 -c "print(1 if $GAS >= 2500 or float('$TEMP') >= 35 else 0)") -eq 1 ]; then
    ALERT="CRITICAL"
    RELAY="true"
  elif [ $(python3 -c "print(1 if $GAS >= 1000 or float('$TEMP') >= 30 or float('$HUMI') >= 70 else 0)") -eq 1 ]; then
    ALERT="WARNING"
    RELAY="true"
  else
    ALERT="SAFE"
    RELAY="false"
  fi

  # Light status
  if [ $(python3 -c "print(1 if $LDR <= 500 else 0)") -eq 1 ]; then
    LIGHT="Dark"
  elif [ $(python3 -c "print(1 if $LDR >= 3500 else 0)") -eq 1 ]; then
    LIGHT="Bright"
  else
    LIGHT="Normal"
  fi

  # Send to Flask
  RESULT=$(curl -s -X POST "$FLASK_URL" \
    -H "Content-Type: application/json" \
    -d "{\"device_id\":\"ESP32_ENV_01\",\"temperature\":$TEMP,\"humidity\":$HUMI,\"gas_raw\":$GAS,\"air_quality\":\"$AIR\",\"ldr_raw\":$LDR,\"light_status\":\"$LIGHT\",\"sound_raw\":$SOUND,\"presence_cm\":$PRESENCE,\"alert_level\":\"$ALERT\",\"relay_active\":$RELAY}")

  COUNT=$((COUNT + 1))
  ID=$(echo $RESULT | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('id','?'))" 2>/dev/null)
  
  TIME=$(date +"%H:%M:%S")
  
  if [ "$ALERT" = "CRITICAL" ]; then
    ICON="🔴"
  elif [ "$ALERT" = "WARNING" ]; then
    ICON="🟡"
  else
    ICON="🟢"
  fi

  echo "[$TIME] $ICON Record #$ID saved (total: $COUNT)"
  echo "         Temp:${TEMP}°C | Humi:${HUMI}% | Gas:${GAS}(${AIR}) | Alert:${ALERT}"
  echo ""

  sleep $INTERVAL
done
