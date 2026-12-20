import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:provider/provider.dart';
import 'package:app_dev/models/dummy_data.dart';
import 'package:app_dev/models/stock.dart';
import 'package:app_dev/providers/watchlist_provider.dart';

class DailyCloseScreen extends StatefulWidget {
  const DailyCloseScreen({super.key});

  @override
  State<DailyCloseScreen> createState() => _DailyCloseScreenState();
}

class _DailyCloseScreenState extends State<DailyCloseScreen> {
  final FlutterTts _tts = FlutterTts();
  KseIndexData? _kse100;
  bool _isLoadingIndex = true;
  bool _isSpeaking = false;

  @override
  void initState() {
    super.initState();
    _initTts();
    _loadIndex();
  }

  Future<void> _initTts() async {
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(0.48);
    _tts.setCompletionHandler(() {
      if (mounted) setState(() => _isSpeaking = false);
    });
    _tts.setCancelHandler(() {
      if (mounted) setState(() => _isSpeaking = false);
    });
  }

  Future<void> _loadIndex() async {
    setState(() => _isLoadingIndex = true);
    final idx = await fetchKse100Index();
    if (mounted) {
      setState(() {
        _kse100 = idx;
        _isLoadingIndex = false;
      });
    }
  }

  String _buildWrittenWrap(List<Stock> stocks) {
    final buffer = StringBuffer();
    if (_kse100 != null) {
      final dir = _kse100!.changePercent >= 0 ? 'gained' : 'dropped';
      buffer.write(
        'The KSE 100 index closed at ${_kse100!.points.toStringAsFixed(0)} points, '
            'having $dir ${_kse100!.changePercent.abs().toStringAsFixed(2)} percent. ',
      );
    }

    if (stocks.isNotEmpty) {
      final sorted = [...stocks]..sort((a, b) => b.dailyChangePercent.compareTo(a.dailyChangePercent));
      final top = sorted.first;
      final bottom = sorted.last;
      buffer.write(
        'In your watchlist of ${stocks.length} stocks, the top performer was ${top.name} (${top.symbol}) '
            'at ${top.dailyChangePercent >= 0 ? 'plus' : 'minus'} ${top.dailyChangePercent.abs().toStringAsFixed(2)} percent, '
            'while ${bottom.name} (${bottom.symbol}) closed at '
            '${bottom.dailyChangePercent >= 0 ? 'plus' : 'minus'} ${bottom.dailyChangePercent.abs().toStringAsFixed(2)} percent.',
      );
    }
    return buffer.toString().trim();
  }

  Future<void> _toggleAudio(String wrapText) async {
    if (_isSpeaking) {
      await _tts.stop();
      setState(() => _isSpeaking = false);
    } else {
      if (wrapText.isEmpty) return;
      setState(() => _isSpeaking = true);
      await _tts.speak(wrapText);
    }
  }

  Widget _buildBarChart(List<Stock> stocks) {
    return SizedBox(
      height: 200,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          gridData: const FlGridData(show: true, drawVerticalLine: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= stocks.length) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      stocks[idx].symbol,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: List.generate(stocks.length, (i) {
            final pct = stocks[i].dailyChangePercent;
            return BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: pct,
                  width: 22,
                  color: pct >= 0 ? Colors.green : Colors.red,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WatchlistProvider>();
    final stocks = provider.stocks;
    final wrapText = _buildWrittenWrap(stocks);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Close'),
        actions: [
          if (wrapText.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.copy),
              tooltip: 'Copy Wrap',
              onPressed: () {
                Clipboard.setData(ClipboardData(text: wrapText));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Market wrap copied')),
                );
              },
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () async {
              await Future.wait([_loadIndex(), provider.refreshPrices()]);
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([_loadIndex(), provider.refreshPrices()]);
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // 1. KSE-100 Index Movement Card
            Card(
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Colors.teal,
                  child: Icon(Icons.account_balance, color: Colors.white),
                ),
                title: const Text('KSE-100 Index', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(_isLoadingIndex ? 'Loading index...' : 'Benchmark Market Close'),
                trailing: _kse100 == null
                    ? const Text('--')
                    : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _kse100!.points.toStringAsFixed(2),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    Text(
                      '${_kse100!.changePercent >= 0 ? '+' : ''}${_kse100!.changePercent.toStringAsFixed(2)}%',
                      style: TextStyle(
                        color: _kse100!.changePercent >= 0 ? Colors.green : Colors.red,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // 2. Written Wrap + Audio Recap Card (Milestone 6)
            if (wrapText.isNotEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Market Wrap & Audio Recap',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          FilledButton.icon(
                            onPressed: () => _toggleAudio(wrapText),
                            icon: Icon(_isSpeaking ? Icons.stop : Icons.volume_up),
                            label: Text(_isSpeaking ? 'Stop' : 'Listen'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(wrapText, style: const TextStyle(height: 1.4)),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),

            // 3. Daily % Change Bar Chart (Milestone 5)
            if (stocks.isNotEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Watchlist Daily Move (%)',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 16),
                      _buildBarChart(stocks),
                    ],
                  ),
                ),
              )
            else
              const Padding(
                padding: EdgeInsets.only(top: 60),
                child: Center(
                  child: Text(
                    'Add stocks in your Watchlist tab to view daily charts and gainers/losers.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
