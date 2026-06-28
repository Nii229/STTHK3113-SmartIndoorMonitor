import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/sensor_data.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import 'analysis_screen.dart';
import 'history_screen.dart';
import 'settings_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  SensorData? _data;
  bool _connected = false;
  Timer? _timer;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _fetchData();
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => _fetchData());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _fetchData() async {
    final data = await ApiService.fetchLatest();
    if (mounted) setState(() { _data = data; _connected = data != null; });
  }

  Future<void> _fanControl(String action) async {
    HapticFeedback.lightImpact();
    if (action == 'on')   await ApiService.fanOn();
    if (action == 'off')  await ApiService.fanOff();
    if (action == 'auto') await ApiService.fanAuto();
    _fetchData();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppTheme.bg,
        // Use persistent layout — only VALUES rebuild, not the whole screen
        body: Column(children: [
          _buildHeader(),
          Expanded(
            child: IndexedStack(index: _selectedIndex, children: [
              _buildDashboard(),
              const AnalysisScreen(),
              const HistoryScreen(),
              const SettingsScreen(),
            ]),
          ),
          _buildBottomNav(),
        ]),
      ),
    );
  }

  // ── Header — never rebuilds ───────────────────────────
  Widget _buildHeader() {
    return SafeArea(
      bottom: false,
      child: Container(
        color: AppTheme.bg,
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
        child: Row(children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('EnvMonitor',
              style: TextStyle(
                color: Color(0xFF3C2A1E),
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              )),
            const Text('Smart Indoor System',
              style: TextStyle(
                color: AppTheme.textTertiary,
                fontSize: 11,
                letterSpacing: 0.3,
              )),
          ]),
          const Spacer(),
          Row(children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              width: 7, height: 7,
              decoration: BoxDecoration(
                color: _connected ? AppTheme.safe : AppTheme.danger,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              _connected ? 'Live' : 'Offline',
              style: TextStyle(
                color: _connected ? AppTheme.safe : AppTheme.danger,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              )),
          ]),
        ]),
      ),
    );
  }

  // ── Dashboard — scrollable, but layout is stable ──────
  Widget _buildDashboard() {
    if (!_connected || _data == null) return _buildOffline();
    final d = _data!;
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      // Key ensures Flutter reuses the scroll position, not rebuilds
      key: const PageStorageKey('dashboard'),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _buildAlertCard(d),
        const SizedBox(height: 20),
        _label('Environment'),
        const SizedBox(height: 10),
        _buildTempHumi(d),
        const SizedBox(height: 10),
        _buildSensorRow(d),
        const SizedBox(height: 20),
        _label('Control'),
        const SizedBox(height: 10),
        _buildFanControl(d),
        const SizedBox(height: 20),
        _label('System'),
        const SizedBox(height: 10),
        _buildSystemInfo(d),
        const SizedBox(height: 8),
      ]),
    );
  }

  Widget _buildOffline() {
    return Center(child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 64, height: 64,
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.border),
          ),
          child: const Icon(Icons.wifi_off_rounded,
              color: AppTheme.textTertiary, size: 28),
        ),
        const SizedBox(height: 16),
        const Text('No Connection',
          style: TextStyle(color: Color(0xFF3C2A1E),
              fontSize: 16, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        const Text('Connect to EnvMonitor WiFi',
          style: TextStyle(color: AppTheme.textTertiary, fontSize: 13)),
        const SizedBox(height: 20),
        const SizedBox(width: 16, height: 16,
          child: CircularProgressIndicator(
            strokeWidth: 1.5, color: AppTheme.champagne)),
      ],
    ));
  }

  // ── Alert Card ────────────────────────────────────────
  Widget _buildAlertCard(SensorData d) {
    final level = d.alertLevel;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppTheme.alertGradient(level),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(children: [
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppTheme.alertLabel(level),
              style: const TextStyle(
                color: Colors.white, fontSize: 18,
                fontWeight: FontWeight.w700, letterSpacing: -0.3,
              )),
            const SizedBox(height: 4),
            Text(AppTheme.alertSub(level),
              style: TextStyle(
                color: Colors.white.withOpacity(0.8), fontSize: 12,
              )),
          ],
        )),
        const SizedBox(width: 16),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${d.uptime}s',
            style: TextStyle(
              color: Colors.white.withOpacity(0.7),
              fontSize: 11, fontWeight: FontWeight.w500,
            )),
          const SizedBox(height: 2),
          Text('uptime',
            style: TextStyle(
              color: Colors.white.withOpacity(0.5), fontSize: 9,
            )),
        ]),
      ]),
    );
  }

  // ── Temp + Humidity ───────────────────────────────────
  Widget _buildTempHumi(SensorData d) {
    return Row(children: [
      Expanded(child: _bigReadingCard(
        value: d.temperature.toStringAsFixed(1),
        unit: '°C',
        label: 'Temperature',
        // FIX: shorter tag text to avoid overflow
        tag: d.temperature >= 35 ? 'Hot'
            : d.temperature >= 30 ? 'Warm' : 'OK',
        tagColor: d.temperature >= 35 ? AppTheme.danger
            : d.temperature >= 30 ? AppTheme.warning : AppTheme.safe,
      )),
      const SizedBox(width: 10),
      Expanded(child: _bigReadingCard(
        value: d.humidity.toStringAsFixed(0),
        unit: '%',
        label: 'Humidity',
        tag: d.humidity >= 70 ? 'High' : 'OK',
        tagColor: d.humidity >= 70 ? AppTheme.warning : AppTheme.safe,
      )),
    ]);
  }

  Widget _bigReadingCard({
    required String value,
    required String unit,
    required String label,
    required String tag,
    required Color tagColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border, width: 0.8),
        boxShadow: [BoxShadow(
          color: const Color(0xFF3C2A1E).withOpacity(0.04),
          blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTheme.textTertiary, fontSize: 10,
                letterSpacing: 0.6, fontWeight: FontWeight.w500,
              )),
          ),
          const SizedBox(width: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: tagColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: tagColor.withOpacity(0.3), width: 0.5),
            ),
            child: Text(tag,
              style: TextStyle(color: tagColor, fontSize: 9,
                  fontWeight: FontWeight.w700)),
          ),
        ]),
        const SizedBox(height: 10),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Flexible(
            child: Text(value,
              style: const TextStyle(
                color: Color(0xFF3C2A1E), fontSize: 36,
                fontWeight: FontWeight.w300, letterSpacing: -1.5,
                height: 1,
              )),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 3, left: 2),
            child: Text(unit,
              style: const TextStyle(
                color: AppTheme.textSecondary, fontSize: 13,
                fontWeight: FontWeight.w400,
              )),
          ),
        ]),
      ]),
    );
  }

  // ── Sensor Row ────────────────────────────────────────
  Widget _buildSensorRow(SensorData d) {
    return Row(children: [
      Expanded(child: _miniCard('Air', d.airQuality == 'Good' ? 'Good'
          : d.airQuality == 'Moderate' ? 'Mod' : 'Bad',
          '${d.gasRaw}',
          d.airQuality == 'Good' ? AppTheme.safe
          : d.airQuality == 'Moderate' ? AppTheme.warning : AppTheme.danger)),
      const SizedBox(width: 8),
      Expanded(child: _miniCard('Light', d.lightStatus, '${d.ldrRaw}',
          d.lightStatus == 'Normal' ? AppTheme.safe : AppTheme.warning)),
      const SizedBox(width: 8),
      Expanded(child: _miniCard('Noise',
          d.soundRaw >= 300 ? 'Loud' : 'Quiet', '${d.soundRaw}',
          d.soundRaw >= 300 ? AppTheme.warning : AppTheme.safe)),
      const SizedBox(width: 8),
      Expanded(child: _miniCard('Near',
          d.presenceCm < 100 ? 'Yes' : 'No',
          d.presenceCm >= 999 ? '--' : '${d.presenceCm.toStringAsFixed(0)}cm',
          d.presenceCm < 100 ? AppTheme.warning : AppTheme.safe)),
    ]);
  }

  Widget _miniCard(String label, String status, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border, width: 0.8),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
          style: const TextStyle(
            color: AppTheme.textTertiary, fontSize: 9,
            letterSpacing: 0.6, fontWeight: FontWeight.w500,
          )),
        const SizedBox(height: 6),
        Text(status,
          style: TextStyle(color: color, fontSize: 11,
              fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(value,
          style: const TextStyle(color: AppTheme.textTertiary, fontSize: 9)),
      ]),
    );
  }

  // ── Fan Control ───────────────────────────────────────
  Widget _buildFanControl(SensorData d) {
    return Row(children: [
      _fanBtn('Fan On',  false, () => _fanControl('on')),
      const SizedBox(width: 8),
      _fanBtn('Fan Off', false, () => _fanControl('off')),
      const SizedBox(width: 8),
      _fanBtn('Auto',    true,  () => _fanControl('auto')),
    ]);
  }

  Widget _fanBtn(String label, bool isPrimary, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(
            color: isPrimary ? const Color(0xFF3C2A1E) : AppTheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isPrimary ? const Color(0xFF3C2A1E) : AppTheme.border,
              width: 0.8),
          ),
          alignment: Alignment.center,
          child: Text(label,
            style: TextStyle(
              color: isPrimary ? Colors.white : AppTheme.textSecondary,
              fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.2,
            )),
        ),
      ),
    );
  }

  // ── System Info ───────────────────────────────────────
  Widget _buildSystemInfo(SensorData d) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border, width: 0.8),
      ),
      child: Column(children: [
        _infoRow('Device', 'ESP32_ENV_01'),
        _divider(),
        _infoRow('Fan',
            '${d.relayActive ? "ON" : "OFF"}  ·  ${d.fanMode == "auto" ? "Auto" : "Manual"}'),
        _divider(),
        _infoRow('Alert', d.alertLevel,
            color: AppTheme.alertColor(d.alertLevel)),
        _divider(),
        _infoRow('Uptime', '${d.uptime}s'),
      ]),
    );
  }

  Widget _infoRow(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        Text(label,
          style: const TextStyle(color: AppTheme.textTertiary, fontSize: 12)),
        const Spacer(),
        Text(value,
          style: TextStyle(
            color: color ?? AppTheme.textPrimary,
            fontSize: 12, fontWeight: FontWeight.w600,
          )),
      ]),
    );
  }

  Widget _divider() => Container(height: 0.5, color: AppTheme.border);

  Widget _label(String text) => Text(
    text.toUpperCase(),
    style: const TextStyle(
      color: AppTheme.textTertiary, fontSize: 10,
      fontWeight: FontWeight.w700, letterSpacing: 1.5,
    ),
  );

  // ── Bottom Nav ────────────────────────────────────────
  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        border: Border(top: BorderSide(color: AppTheme.border, width: 0.8)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _navItem(0, Icons.home_rounded,    Icons.home_outlined,    'Home'),
              _navItem(1, Icons.bar_chart_rounded,Icons.bar_chart_outlined,'Analysis'),
              _navItem(2, Icons.history_rounded,  Icons.history_outlined,  'History'),
              _navItem(3, Icons.tune_rounded,     Icons.tune_outlined,     'Settings'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(int index, IconData activeIcon,
      IconData inactiveIcon, String label) {
    final isSelected = _selectedIndex == index;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _selectedIndex = index);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF3C2A1E).withOpacity(0.08)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(isSelected ? activeIcon : inactiveIcon,
            color: isSelected
                ? const Color(0xFF3C2A1E) : AppTheme.textTertiary,
            size: 20),
          const SizedBox(height: 3),
          Text(label,
            style: TextStyle(
              color: isSelected
                  ? const Color(0xFF3C2A1E) : AppTheme.textTertiary,
              fontSize: 10,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
            )),
        ]),
      ),
    );
  }
}
