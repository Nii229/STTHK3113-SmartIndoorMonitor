import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: [
        _buildDeviceCard(),
        const SizedBox(height: 24),
        _label('Thresholds'),
        const SizedBox(height: 10),
        _buildThresholds(),
        const SizedBox(height: 24),
        _label('Web Settings'),
        const SizedBox(height: 10),
        _buildWebCard(),
        const SizedBox(height: 24),
        _label('About'),
        const SizedBox(height: 10),
        _buildAbout(),
      ]),
    );
  }

  Widget _buildDeviceCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppTheme.brownGradient,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(
          color: AppTheme.brown.withOpacity(0.2),
          blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: Row(children: [
        Container(
          width: 44, height: 44,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.memory_rounded,
              color: Colors.white, size: 22),
        ),
        const SizedBox(width: 14),
        Column(crossAxisAlignment: CrossAxisAlignment.start,
            children: [
          const Text('ESP32_ENV_01',
            style: TextStyle(color: Colors.white,
                fontSize: 15, fontWeight: FontWeight.w700,
                fontFamily: 'Georgia')),
          const SizedBox(height: 4),
          Row(children: [
            Container(width: 6, height: 6,
              decoration: const BoxDecoration(
                color: Color(0xFF90EE90),
                shape: BoxShape.circle)),
            const SizedBox(width: 5),
            Text('Connected  ·  Access Point',
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 11)),
          ]),
        ]),
      ]),
    );
  }

  Widget _buildThresholds() {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: 18, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border, width: 0.8),
      ),
      child: Column(children: [
        _thresh('Temperature Warning', '30.0°C', AppTheme.warning),
        _div(),
        _thresh('Temperature Critical', '35.0°C', AppTheme.danger),
        _div(),
        _thresh('Humidity Warning', '70%', AppTheme.warning),
        _div(),
        _thresh('Gas Warning', '1000 ADC', AppTheme.warning),
        _div(),
        _thresh('Gas Critical', '2500 ADC', AppTheme.danger),
        _div(),
        _thresh('Noise Threshold', '300 ADC', AppTheme.warning),
        _div(),
        _thresh('Presence Distance', '100 cm', AppTheme.brownMid),
      ]),
    );
  }

  Widget _thresh(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        Text(label,
          style: TextStyle(color: AppTheme.textSecondary,
              fontSize: 12)),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(
              horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: color.withOpacity(0.08),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
                color: color.withOpacity(0.2), width: 0.5),
          ),
          child: Text(value,
            style: TextStyle(color: color, fontSize: 11,
                fontWeight: FontWeight.w700)),
        ),
      ]),
    );
  }

  Widget _buildWebCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceWarm,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border, width: 0.8),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: [
        Text('Change Thresholds',
          style: TextStyle(color: AppTheme.brown,
              fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Text(
          'Connect to EnvMonitor-ESP32 WiFi, then open a browser and navigate to the settings page.',
          style: TextStyle(color: AppTheme.textSecondary,
              fontSize: 12, height: 1.5)),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(
              horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
                color: AppTheme.border, width: 0.8),
          ),
          child: Row(children: [
            Icon(Icons.link_rounded,
                color: AppTheme.textTertiary, size: 13),
            const SizedBox(width: 6),
            Text('http://192.168.4.1/settings',
              style: TextStyle(color: AppTheme.brownMid,
                  fontSize: 11, fontFamily: 'Courier')),
          ]),
        ),
      ]),
    );
  }

  Widget _buildAbout() {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: 18, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border, width: 0.8),
      ),
      child: Column(children: [
        _aboutRow('Course', 'STTHK3113'),
        _div(),
        _aboutRow('Project', 'Smart Indoor Monitor'),
        _div(),
        _aboutRow('Student', 'Nur Fatini  ·  301193'),
        _div(),
        _aboutRow('University', 'UUM'),
        _div(),
        _aboutRow('Version', '3.0  Cream Edition'),
      ]),
    );
  }

  Widget _aboutRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        Text(label,
          style: TextStyle(color: AppTheme.textTertiary,
              fontSize: 12)),
        const Spacer(),
        Text(value,
          style: TextStyle(color: AppTheme.textPrimary,
              fontSize: 12, fontWeight: FontWeight.w600)),
      ]),
    );
  }

  Widget _div() => Container(
      height: 0.5, color: AppTheme.border);

  Widget _label(String text) => Text(
    text.toUpperCase(),
    style: TextStyle(color: AppTheme.textTertiary,
        fontSize: 10, fontWeight: FontWeight.w700,
        letterSpacing: 1.5),
  );

  Color get brownMid => AppTheme.brownMid;
}
