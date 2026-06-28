import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/sensor_data.dart';

class ApiService {
  // ESP32 Access Point IP — always fixed
  static const String baseUrl = 'http://172.20.10.5';
  static const Duration timeout = Duration(seconds: 5);

  // Fetch latest sensor reading
  static Future<SensorData?> fetchLatest() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/latest'))
          .timeout(timeout);
      if (res.statusCode == 200) {
        return SensorData.fromJson(jsonDecode(res.body));
      }
    } catch (_) {}
    return null;
  }

  // Fetch analysis stats
  static Future<AnalysisData?> fetchAnalysis() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/analysis'))
          .timeout(timeout);
      if (res.statusCode == 200) {
        return AnalysisData.fromJson(jsonDecode(res.body));
      }
    } catch (_) {}
    return null;
  }

  // Fetch history
  static Future<List<HistoryEntry>> fetchHistory() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/history'))
          .timeout(timeout);
      if (res.statusCode == 200) {
        final List list = jsonDecode(res.body);
        return list.map((e) => HistoryEntry.fromJson(e)).toList();
      }
    } catch (_) {}
    return [];
  }

  // Fan controls
  static Future<bool> fanOn()   => _get('$baseUrl/fan/on');
  static Future<bool> fanOff()  => _get('$baseUrl/fan/off');
  static Future<bool> fanAuto() => _get('$baseUrl/fan/auto');

  static Future<bool> _get(String url) async {
    try {
      await http.get(Uri.parse(url)).timeout(timeout);
      return true;
    } catch (_) {
      return false;
    }
  }
}
