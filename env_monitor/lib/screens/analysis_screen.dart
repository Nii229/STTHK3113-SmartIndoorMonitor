import 'dart:async';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/sensor_data.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class AnalysisScreen extends StatefulWidget {
  const AnalysisScreen({super.key});
  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen>
    with AutomaticKeepAliveClientMixin {

  @override
  bool get wantKeepAlive => true;
  AnalysisData? _analysis;
  List<HistoryEntry> _history = [];
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _fetch();
    _timer = Timer.periodic(
        const Duration(seconds: 5), (_) => _fetch());
  }

  @override
  void dispose() { _timer?.cancel(); super.dispose(); }

  Future<void> _fetch() async {
    final a = await ApiService.fetchAnalysis();
    final h = await ApiService.fetchHistory();
    if (mounted) setState(() { _analysis = a; _history = h; });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _label('Temperature Trend'),
        const SizedBox(height: 10),
        _buildChart(),
        const SizedBox(height: 24),
        _label('Statistics'),
        const SizedBox(height: 10),
        if (_analysis != null) ...[
          _buildStats(),
          const SizedBox(height: 24),
          _label('Alert Summary'),
          const SizedBox(height: 10),
          _buildAlertSummary(),
          const SizedBox(height: 24),
          _label('Assessment'),
          const SizedBox(height: 10),
          _buildAssessment(),
        ],
      ]),
    );
  }

  Widget _buildChart() {
    if (_history.isEmpty) {
      return Container(
        height: 160,
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border, width: 0.8),
        ),
        child: Center(child: Text('Collecting data...',
          style: TextStyle(color: AppTheme.textTertiary,
              fontSize: 12))),
      );
    }

    final spots = _history.asMap().entries
        .map((e) => FlSpot(e.key.toDouble(), e.value.temp))
        .toList();
    final temps = _history.map((h) => h.temp).toList();
    final minT = temps.reduce((a, b) => a < b ? a : b) - 1;
    final maxT = temps.reduce((a, b) => a > b ? a : b) + 1;

    return Container(
      height: 180,
      padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border, width: 0.8),
        boxShadow: [BoxShadow(
          color: AppTheme.brown.withOpacity(0.04),
          blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: LineChart(LineChartData(
        minY: minT, maxY: maxT,
        gridData: FlGridData(
          show: true,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: AppTheme.border, strokeWidth: 0.5),
          getDrawingVerticalLine: (_) =>
              FlLine(color: AppTheme.border, strokeWidth: 0.5),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(sideTitles: SideTitles(
            showTitles: true, reservedSize: 32,
            getTitlesWidget: (v, _) => Text('${v.toInt()}°',
              style: TextStyle(color: AppTheme.textTertiary,
                  fontSize: 9)),
          )),
          bottomTitles: AxisTitles(
              sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(
              sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(
              sideTitles: SideTitles(showTitles: false)),
        ),
        lineBarsData: [LineChartBarData(
          spots: spots,
          isCurved: true,
          color: AppTheme.brownMid,
          barWidth: 2,
          dotData: FlDotData(show: false),
          belowBarData: BarAreaData(
            show: true,
            gradient: LinearGradient(
              colors: [
                AppTheme.champagne.withOpacity(0.3),
                AppTheme.champagne.withOpacity(0.0),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        )],
      )),
    );
  }

  Widget _buildStats() {
    final a = _analysis!;
    return Row(children: [
      _statCard('Average',
          '${a.avgTemp.toStringAsFixed(1)}°', AppTheme.brownMid),
      const SizedBox(width: 8),
      _statCard('Highest',
          '${a.maxTemp.toStringAsFixed(1)}°', AppTheme.danger),
      const SizedBox(width: 8),
      _statCard('Lowest',
          '${a.minTemp.toStringAsFixed(1)}°', AppTheme.safe),
    ]);
  }

  Widget _statCard(String label, String value, Color color) {
    return Expanded(child: Container(
      padding: const EdgeInsets.symmetric(
          vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border, width: 0.8),
        boxShadow: [BoxShadow(
          color: AppTheme.brown.withOpacity(0.04),
          blurRadius: 8, offset: const Offset(0, 3))],
      ),
      child: Column(children: [
        Text(value,
          style: TextStyle(color: color, fontSize: 22,
              fontWeight: FontWeight.w300,
              fontFamily: 'Georgia', letterSpacing: -0.5)),
        const SizedBox(height: 4),
        Text(label,
          style: TextStyle(color: AppTheme.textTertiary,
              fontSize: 10, letterSpacing: 0.5)),
      ]),
    ));
  }

  Widget _buildAlertSummary() {
    final a = _analysis!;
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: 18, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border, width: 0.8),
      ),
      child: Column(children: [
        _alertRow('Safe readings',
            a.totalReads - a.warnCount - a.critCount, AppTheme.safe),
        _divider(),
        _alertRow('Warning events', a.warnCount, AppTheme.warning),
        _divider(),
        _alertRow('Critical events', a.critCount, AppTheme.danger),
        _divider(),
        _alertRow('Total readings',
            a.totalReads, AppTheme.textSecondary),
      ]),
    );
  }

  Widget _alertRow(String label, int count, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        Container(width: 3, height: 14,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 10),
        Text(label,
          style: TextStyle(color: AppTheme.textSecondary,
              fontSize: 12)),
        const Spacer(),
        Text(count.toString(),
          style: TextStyle(color: color, fontSize: 14,
              fontWeight: FontWeight.w700)),
      ]),
    );
  }

  Widget _buildAssessment() {
    final a = _analysis!;
    String msg; Color color;
    if (a.critCount > 0) {
      msg = 'Critical conditions detected. Improve ventilation immediately.';
      color = AppTheme.danger;
    } else if (a.warnCount > a.totalReads * 0.3) {
      msg = 'Frequent warnings. Monitor temperature and air quality.';
      color = AppTheme.warning;
    } else {
      msg = 'Environment is healthy and comfortable.';
      color = AppTheme.safe;
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: color.withOpacity(0.2), width: 0.8),
      ),
      child: Row(children: [
        Container(width: 3, height: 40,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 12),
        Expanded(child: Text(msg,
          style: TextStyle(color: color, fontSize: 13,
              height: 1.5))),
      ]),
    );
  }

  Widget _divider() => Container(
      height: 0.5, color: AppTheme.border);

  Widget _label(String text) => Text(
    text.toUpperCase(),
    style: TextStyle(color: AppTheme.textTertiary, fontSize: 10,
        fontWeight: FontWeight.w700, letterSpacing: 1.5),
  );
}
