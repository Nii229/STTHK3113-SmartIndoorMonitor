import 'dart:async';
import 'package:flutter/material.dart';
import '../models/sensor_data.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with AutomaticKeepAliveClientMixin {

  List<HistoryEntry> _history = [];
  Timer? _timer;
  bool _loading = true;

  // Keep state alive when switching tabs
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _fetch();
    // Poll every 5 seconds — history updates when new records saved
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _fetch());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _fetch() async {
    final h = await ApiService.fetchHistory();
    if (mounted) {
      setState(() {
        _history = h.reversed.toList();
        _loading = false;
      });
    }
  }

  Color _alertColor(String a) => a == 'CRITICAL'
      ? AppTheme.danger
      : a == 'WARNING' ? AppTheme.warning : AppTheme.safe;

  @override
  Widget build(BuildContext context) {
    super.build(context); // required for AutomaticKeepAliveClientMixin

    if (_loading) {
      return const Center(child: CircularProgressIndicator(
        strokeWidth: 1.5, color: AppTheme.champagne));
    }

    if (_history.isEmpty) {
      return Center(child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.history_rounded,
              color: AppTheme.textTertiary, size: 40),
          const SizedBox(height: 12),
          const Text('No history yet',
            style: TextStyle(color: AppTheme.textTertiary, fontSize: 13)),
          const SizedBox(height: 8),
          Text('Data will appear as readings come in',
            style: TextStyle(color: AppTheme.textTertiary.withOpacity(0.6),
                fontSize: 11)),
        ],
      ));
    }

    return RefreshIndicator(
      color: AppTheme.champagne,
      backgroundColor: AppTheme.surface,
      onRefresh: _fetch,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        itemCount: _history.length,
        itemBuilder: (context, i) {
          final h = _history[i];
          final color = _alertColor(h.alert);
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.border, width: 0.8),
            ),
            child: Row(children: [
              // Left accent bar
              Container(
                width: 3, height: 56,
                margin: const EdgeInsets.only(right: 14),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Text('Reading #${_history.length - i}',
                      style: const TextStyle(
                        color: Color(0xFF3C2A1E), fontSize: 12,
                        fontWeight: FontWeight.w700,
                      )),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: color.withOpacity(0.25), width: 0.5),
                      ),
                      child: Text(h.alert,
                        style: TextStyle(color: color, fontSize: 9,
                            fontWeight: FontWeight.w700)),
                    ),
                  ]),
                  const SizedBox(height: 10),
                  Row(children: [
                    _dp('${h.temp.toStringAsFixed(1)}°', 'Temp'),
                    _sep(),
                    _dp('${h.humi.toStringAsFixed(0)}%', 'Humi'),
                    _sep(),
                    _dp('${h.gas}', 'Gas'),
                    _sep(),
                    _dp('${h.ldr}', 'Light'),
                    _sep(),
                    _dp('${h.sound}', 'Noise'),
                  ]),
                ],
              )),
            ]),
          );
        },
      ),
    );
  }

  Widget _dp(String value, String label) {
    return Expanded(child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value,
          style: const TextStyle(color: Color(0xFF3C2A1E),
              fontSize: 11, fontWeight: FontWeight.w600)),
        Text(label,
          style: const TextStyle(color: AppTheme.textTertiary, fontSize: 9)),
      ],
    ));
  }

  Widget _sep() => Container(
    width: 0.5, height: 28,
    margin: const EdgeInsets.symmetric(horizontal: 2),
    color: AppTheme.border,
  );
}
