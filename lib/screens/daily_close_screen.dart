import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:provider/provider.dart';
import '../providers/watchlist_provider.dart';

class DailyCloseScreen extends StatefulWidget {
  const DailyCloseScreen({super.key});

  @override
  State<DailyCloseScreen> createState() => _DailyCloseScreenState();
}

class _DailyCloseScreenState extends State<DailyCloseScreen> {
  final FlutterTts _tts = FlutterTts();
  bool _isSpeaking = false;

  @override
  void initState() {
    super.initState();
    _tts.setCompletionHandler(() {
      if (mounted) setState(() => _isSpeaking = false);
    });
    _tts.setCancelHandler(() {
      if (mounted) setState(() => _isSpeaking = false);
    });
    _tts.setErrorHandler((_) {
      if (mounted) setState(() => _isSpeaking = false);
    });
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  String _buildWrapText(WatchlistProvider provider) {
    final buf = StringBuffer();
    if (provider.kse100Value != null && provider.kse100Value! > 0) {
      final chg = provider.kse100ChangePercent ?? 0.0;
      buf.write(
        'KSE 100 Index closed at ${provider.kse100Value!.toStringAsFixed(0)}, '
            '${chg >= 0 ? 'up' : 'down'} ${chg.abs().toStringAsFixed(2)} percent. ',
      );
    } else {
      buf.write('KSE 100 data is not synced yet. ');
    }

    if (provider.stocks.isEmpty) {
      buf.write('Your watchlist is currently empty.');
      return buf.toString();
    }

    final sorted = [...provider.stocks]
      ..sort((a, b) => b.changePercent.compareTo(a.changePercent));
    final top = sorted.first;
    final bottom = sorted.last;

    buf.write(
      'Top mover on your watchlist is ${top.symbol} at '
          '${top.changePercent >= 0 ? '+' : ''}${top.changePercent.toStringAsFixed(2)}%. ',
    );
    if (sorted.length > 1) {
      buf.write(
        'Lagging ticker is ${bottom.symbol} at '
            '${bottom.changePercent >= 0 ? '+' : ''}${bottom.changePercent.toStringAsFixed(2)}%. ',
      );
    }

    final triggered = provider.triggeredAlerts;
    if (triggered.isNotEmpty) {
      final symbols = triggered.map((e) => e.symbol).toSet().join(', ');
      buf.write(
        'Triggered targets or alerts: ${triggered.length} (${symbols}).',
      );
    } else {
      buf.write('No target alerts have been triggered.');
    }

    return buf.toString();
  }

  Future<void> _toggleSpeech(String text) async {
    if (_isSpeaking) {
      await _tts.stop();
      setState(() => _isSpeaking = false);
      return;
    }

    setState(() => _isSpeaking = true);
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(0.48);
    await _tts.speak(text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<WatchlistProvider>();
    final wrapText = _buildWrapText(provider);
    final kseVal = provider.kse100Value;
    final kseChg = provider.kse100ChangePercent ?? 0.0;
    final ksePositive = kseChg >= 0;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Expanded(
              child: Text(
                'Daily Close Recap',
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              tooltip: _isSpeaking ? 'Stop recap' : 'Play audio recap',
              onPressed: () => _toggleSpeech(wrapText),
              icon: Icon(
                _isSpeaking ? Icons.stop_circle : Icons.play_circle_fill,
              ),
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: provider.refreshAll,
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            // KSE-100 Card
            Card(
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.45),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'KSE-100 Index',
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            kseVal != null && kseVal > 0
                                ? kseVal.toStringAsFixed(2)
                                : '--',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (kseVal != null && kseVal > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: (ksePositive ? Colors.green : Colors.red)
                              .withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${ksePositive ? '+' : ''}${kseChg.toStringAsFixed(2)}%',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: ksePositive
                                ? Colors.green.shade800
                                : Colors.red.shade800,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // fl_chart Bar Chart of Watchlist Daily Moves
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Watchlist Daily Moves (%)',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (provider.stocks.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 28),
                        child: Center(
                          child: Text('Add stocks to see daily move chart.'),
                        ),
                      )
                    else
                      SizedBox(
                        height: 220,
                        child: BarChart(
                          BarChartData(
                            alignment: BarChartAlignment.spaceAround,
                            gridData: const FlGridData(show: true),
                            borderData: FlBorderData(show: false),
                            titlesData: FlTitlesData(
                              topTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                              rightTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  getTitlesWidget: (value, meta) {
                                    final idx = value.toInt();
                                    if (idx < 0 ||
                                        idx >= provider.stocks.length) {
                                      return const SizedBox.shrink();
                                    }
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(
                                        provider.stocks[idx].symbol,
                                        style: const TextStyle(fontSize: 10),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            barGroups: List.generate(
                              provider.stocks.length,
                                  (i) {
                                final s = provider.stocks[i];
                                final isPos = s.changePercent >= 0;
                                return BarChartGroupData(
                                  x: i,
                                  barRods: [
                                    BarChartRodData(
                                      toY: s.changePercent,
                                      width: 16,
                                      color: isPos
                                          ? Colors.green.shade600
                                          : Colors.red.shade600,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Written Market Wrap Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Written Market Wrap',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => _toggleSpeech(wrapText),
                          icon: Icon(
                            _isSpeaking ? Icons.stop : Icons.volume_up,
                            size: 18,
                          ),
                          label: Text(_isSpeaking ? 'Stop' : 'Listen'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      wrapText,
                      style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}