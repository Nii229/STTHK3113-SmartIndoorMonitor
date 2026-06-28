class SensorData {
  final double temperature;
  final double humidity;
  final int gasRaw;
  final String airQuality;
  final int ldrRaw;
  final String lightStatus;
  final int soundRaw;
  final double presenceCm;
  final String alertLevel;
  final bool relayActive;
  final String fanMode;
  final int uptime;

  SensorData({
    required this.temperature,
    required this.humidity,
    required this.gasRaw,
    required this.airQuality,
    required this.ldrRaw,
    required this.lightStatus,
    required this.soundRaw,
    required this.presenceCm,
    required this.alertLevel,
    required this.relayActive,
    required this.fanMode,
    required this.uptime,
  });

  factory SensorData.fromJson(Map<String, dynamic> json) {
    return SensorData(
      temperature: (json['temperature'] ?? 0).toDouble(),
      humidity:    (json['humidity']    ?? 0).toDouble(),
      gasRaw:      (json['gas_raw']     ?? 0).toInt(),
      airQuality:  json['air_quality']  ?? 'Unknown',
      ldrRaw:      (json['ldr_raw']     ?? 0).toInt(),
      lightStatus: json['light_status'] ?? 'Unknown',
      soundRaw:    (json['sound_raw']   ?? 0).toInt(),
      presenceCm:  (json['presence_cm'] ?? 999).toDouble(),
      alertLevel:  json['alert_level']  ?? 'SAFE',
      relayActive: json['relay_active'] ?? false,
      fanMode:     json['fan_mode']     ?? 'auto',
      uptime:      (json['uptime']      ?? 0).toInt(),
    );
  }
}

class AnalysisData {
  final double avgTemp;
  final double maxTemp;
  final double minTemp;
  final double avgHumi;
  final int warnCount;
  final int critCount;
  final int totalReads;

  AnalysisData({
    required this.avgTemp,
    required this.maxTemp,
    required this.minTemp,
    required this.avgHumi,
    required this.warnCount,
    required this.critCount,
    required this.totalReads,
  });

  factory AnalysisData.fromJson(Map<String, dynamic> json) {
    return AnalysisData(
      avgTemp:    (json['avg_temp']    ?? 0).toDouble(),
      maxTemp:    (json['max_temp']    ?? 0).toDouble(),
      minTemp:    (json['min_temp']    ?? 0).toDouble(),
      avgHumi:    (json['avg_humi']    ?? 0).toDouble(),
      warnCount:  (json['warn_count']  ?? 0).toInt(),
      critCount:  (json['crit_count']  ?? 0).toInt(),
      totalReads: (json['total_reads'] ?? 0).toInt(),
    );
  }
}

class HistoryEntry {
  final double temp;
  final double humi;
  final int gas;
  final int ldr;
  final int sound;
  final String alert;

  HistoryEntry({
    required this.temp,
    required this.humi,
    required this.gas,
    required this.ldr,
    required this.sound,
    required this.alert,
  });

  factory HistoryEntry.fromJson(Map<String, dynamic> json) {
    return HistoryEntry(
      temp:  (json['temp']  ?? 0).toDouble(),
      humi:  (json['humi']  ?? 0).toDouble(),
      gas:   (json['gas']   ?? 0).toInt(),
      ldr:   (json['ldr']   ?? 0).toInt(),
      sound: (json['sound'] ?? 0).toInt(),
      alert: json['alert']  ?? 'SAFE',
    );
  }
}
