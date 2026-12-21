import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/dummy_data.dart';
import '../models/stock.dart';
import '../services/notification_service.dart';

enum AlertOperator { gte, lte }

class AlertRule {
  final String id;
  final String symbol;
  final AlertOperator operator;
  final double targetPrice;
  final DateTime createdAt;
  final DateTime? triggeredAt;
  final double? triggeredPrice;
  final String source; // 'rule' | 'upper_target' | 'lower_target'

  const AlertRule({
    required this.id,
    required this.symbol,
    required this.operator,
    required this.targetPrice,
    required this.createdAt,
    this.triggeredAt,
    this.triggeredPrice,
    this.source = 'rule',
  });

  bool get isTriggered => triggeredAt != null;

  AlertRule copyWith({
    String? id,
    String? symbol,
    AlertOperator? operator,
    double? targetPrice,
    DateTime? createdAt,
    DateTime? triggeredAt,
    double? triggeredPrice,
    String? source,
  }) {
    return AlertRule(
      id: id ?? this.id,
      symbol: symbol ?? this.symbol,
      operator: operator ?? this.operator,
      targetPrice: targetPrice ?? this.targetPrice,
      createdAt: createdAt ?? this.createdAt,
      triggeredAt: triggeredAt ?? this.triggeredAt,
      triggeredPrice: triggeredPrice ?? this.triggeredPrice,
      source: source ?? this.source,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'symbol': symbol,
    'operator': operator.name,
    'targetPrice': targetPrice,
    'createdAt': createdAt.toIso8601String(),
    'triggeredAt': triggeredAt?.toIso8601String(),
    'triggeredPrice': triggeredPrice,
    'source': source,
  };

  factory AlertRule.fromJson(Map<String, dynamic> json) => AlertRule(
    id: json['id'] as String,
    symbol: (json['symbol'] as String).toUpperCase(),
    operator: json['operator'] == 'lte'
        ? AlertOperator.lte
        : AlertOperator.gte,
    targetPrice: (json['targetPrice'] as num).toDouble(),
    createdAt: DateTime.parse(json['createdAt'] as String),
    triggeredAt: json['triggeredAt'] != null
        ? DateTime.tryParse(json['triggeredAt'] as String)
        : null,
    triggeredPrice: (json['triggeredPrice'] as num?)?.toDouble(),
    source: json['source'] as String? ?? 'rule',
  );
}

class TradeJournalEntry {
  final String id;
  final DateTime date;
  final String symbol;
  final double buyPrice;
  final double sellPrice;
  final int shares;
  final double netPnlPkr;
  final String reason;

  const TradeJournalEntry({
    required this.id,
    required this.date,
    required this.symbol,
    required this.buyPrice,
    required this.sellPrice,
    required this.shares,
    required this.netPnlPkr,
    required this.reason,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'date': date.toIso8601String(),
    'symbol': symbol,
    'buyPrice': buyPrice,
    'sellPrice': sellPrice,
    'shares': shares,
    'netPnlPkr': netPnlPkr,
    'reason': reason,
  };

  factory TradeJournalEntry.fromJson(Map<String, dynamic> json) =>
      TradeJournalEntry(
        id: json['id'] as String,
        date: DateTime.parse(json['date'] as String),
        symbol: (json['symbol'] as String).toUpperCase(),
        buyPrice: (json['buyPrice'] as num).toDouble(),
        sellPrice: (json['sellPrice'] as num).toDouble(),
        shares: (json['shares'] as num).toInt(),
        netPnlPkr: (json['netPnlPkr'] as num).toDouble(),
        reason: json['reason'] as String? ?? '',
      );
}

class WatchlistProvider extends ChangeNotifier {
  static const String _stocksKey = 'psx_watchlist_v1';
  static const String _buyingPowerKey = 'psx_buying_power_v1';
  static const String _alertsKey = 'psx_alerts_v1';
  static const String _journalKey = 'psx_trade_journal_v1';

  // Starts completely empty on fresh install.
  List<Stock> _stocks = [];
  double _buyingPower = 0.0;
  List<AlertRule> _alerts = [];
  List<TradeJournalEntry> _journal = [];
  double? _kse100Value;
  double? _kse100ChangePercent;
  bool _isRefreshing = false;
  String? _lastError;
  DateTime? _lastSyncAt;

  // Tracks active crossing state so repeated polls don't spam identical banners.
  final Set<String> _activeCrossingKeys = {};

  List<Stock> get stocks => List.unmodifiable(_stocks);
  double get buyingPower => _buyingPower;
  List<AlertRule> get alerts => List.unmodifiable(_alerts);
  List<AlertRule> get activeAlerts =>
      _alerts.where((a) => !a.isTriggered && a.source == 'rule').toList();
  List<AlertRule> get triggeredAlerts =>
      _alerts.where((a) => a.isTriggered).toList();
  List<TradeJournalEntry> get journal => List.unmodifiable(_journal);
  double? get kse100Value => _kse100Value;
  double? get kse100ChangePercent => _kse100ChangePercent;
  bool get isRefreshing => _isRefreshing;
  String? get lastError => _lastError;
  DateTime? get lastSyncAt => _lastSyncAt;

  double get totalHoldingsValue =>
      _stocks.fold(0.0, (sum, s) => sum + s.marketValue);

  double get totalCostBasis => _stocks.fold(0.0, (sum, s) => sum + s.costBasis);

  double get totalNetPnlPkr =>
      _stocks.fold(0.0, (sum, s) => sum + (s.netPnlPkr ?? 0.0));

  double get totalNetWorth => totalHoldingsValue + _buyingPower;

  double get cumulativeJournalNetPnl =>
      _journal.fold(0.0, (sum, e) => sum + e.netPnlPkr);

  WatchlistProvider() {
    _loadFromPrefs();
  }

  Future<void> _loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();

    _buyingPower = prefs.getDouble(_buyingPowerKey) ?? 0.0;

    final stocksRaw = prefs.getString(_stocksKey);
    if (stocksRaw != null && stocksRaw.isNotEmpty) {
      final decoded = jsonDecode(stocksRaw) as List<dynamic>;
      _stocks = decoded
          .map((e) => Stock.fromJson(e as Map<String, dynamic>))
          .toList();
    } else {
      _stocks = [];
    }

    final alertsRaw = prefs.getString(_alertsKey);
    if (alertsRaw != null && alertsRaw.isNotEmpty) {
      final decoded = jsonDecode(alertsRaw) as List<dynamic>;
      _alerts = decoded
          .map((e) => AlertRule.fromJson(e as Map<String, dynamic>))
          .toList();
    } else {
      _alerts = [];
    }

    final journalRaw = prefs.getString(_journalKey);
    if (journalRaw != null && journalRaw.isNotEmpty) {
      final decoded = jsonDecode(journalRaw) as List<dynamic>;
      _journal = decoded
          .map((e) => TradeJournalEntry.fromJson(e as Map<String, dynamic>))
          .toList();
    } else {
      _journal = [];
    }

    notifyListeners();
  }

  Future<void> _saveStocks() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _stocksKey,
      jsonEncode(_stocks.map((s) => s.toJson()).toList()),
    );
  }

  Future<void> _saveAlerts() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _alertsKey,
      jsonEncode(_alerts.map((a) => a.toJson()).toList()),
    );
  }

  Future<void> _saveJournal() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _journalKey,
      jsonEncode(_journal.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> setBuyingPower(double value) async {
    _buyingPower = value < 0 ? 0.0 : value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_buyingPowerKey, _buyingPower);
    notifyListeners();
  }

  /// Adds or updates a stock in Watch-only or Holding mode and fetches initial quote.
  Future<void> addOrUpdateStock({
    required String symbol,
    double? avgBuyPrice,
    int shares = 0,
    double? lowerTarget,
    double? upperTarget,
  }) async {
    final cleanSymbol = symbol.toUpperCase().trim();
    if (cleanSymbol.isEmpty) return;

    final existingIdx = _stocks.indexWhere((s) => s.symbol == cleanSymbol);
    Stock base = existingIdx >= 0
        ? _stocks[existingIdx]
        : Stock(symbol: cleanSymbol);

    base = base.copyWith(
      avgBuyPrice: shares > 0 ? avgBuyPrice : null,
      clearAvgBuyPrice: shares <= 0 || avgBuyPrice == null,
      shares: shares > 0 ? shares : 0,
      lowerTarget: lowerTarget,
      clearLowerTarget: lowerTarget == null,
      upperTarget: upperTarget,
      clearUpperTarget: upperTarget == null,
    );

    if (existingIdx >= 0) {
      _stocks[existingIdx] = base;
    } else {
      _stocks.add(base);
    }

    await _saveStocks();
    notifyListeners();

    try {
      final fetched = await fetchSingleStock(cleanSymbol, fallback: base);
      if (fetched != null) {
        await _applyFetchedQuotes({cleanSymbol: fetched});
      }
    } catch (_) {
      // Keep locally saved stock even if initial network call fails.
    }
  }

  /// Validates and saves edits from the StockCard ModalBottomSheet.
  String? updateStockDetails({
    required String symbol,
    double? avgBuyPrice,
    required int shares,
    double? lowerTarget,
    double? upperTarget,
  }) {
    final idx = _stocks.indexWhere((s) => s.symbol == symbol);
    if (idx < 0) return 'Stock not found.';

    final current = _stocks[idx];
    if (lowerTarget != null &&
        upperTarget != null &&
        current.currentPrice > 0) {
      if (!(lowerTarget < current.currentPrice &&
          current.currentPrice < upperTarget)) {
        return 'Targets must satisfy Lower < Current (${current.currentPrice.toStringAsFixed(2)}) < Upper.';
      }
    } else if (lowerTarget != null &&
        upperTarget != null &&
        lowerTarget >= upperTarget) {
      return 'Lower target must be less than upper target.';
    }

    // Reset crossing keys when targets are updated so new crossings fire.
    _activeCrossingKeys.removeWhere((k) => k.startsWith('$symbol:'));

    _stocks[idx] = current.copyWith(
      avgBuyPrice: shares > 0 ? avgBuyPrice : null,
      clearAvgBuyPrice: shares <= 0 || avgBuyPrice == null,
      shares: shares > 0 ? shares : 0,
      lowerTarget: lowerTarget,
      clearLowerTarget: lowerTarget == null,
      upperTarget: upperTarget,
      clearUpperTarget: upperTarget == null,
    );

    _saveStocks();
    notifyListeners();
    return null;
  }

  Future<void> removeStock(String symbol) async {
    final clean = symbol.toUpperCase().trim();
    _stocks.removeWhere((s) => s.symbol == clean);
    _activeCrossingKeys.removeWhere((k) => k.startsWith('$clean:'));
    await _saveStocks();
    notifyListeners();
  }

  Future<void> addAlertRule({
    required String symbol,
    required AlertOperator operator,
    required double targetPrice,
  }) async {
    final rule = AlertRule(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      symbol: symbol.toUpperCase().trim(),
      operator: operator,
      targetPrice: targetPrice,
      createdAt: DateTime.now(),
      source: 'rule',
    );
    _alerts.insert(0, rule);
    await _saveAlerts();
    notifyListeners();
  }

  Future<void> deleteAlert(String id) async {
    _alerts.removeWhere((a) => a.id == id);
    await _saveAlerts();
    notifyListeners();
  }

  Future<void> clearTriggeredAlerts() async {
    _alerts.removeWhere((a) => a.isTriggered);
    await _saveAlerts();
    notifyListeners();
  }

  Future<void> addJournalEntry(TradeJournalEntry entry) async {
    _journal.insert(0, entry);
    await _saveJournal();
    notifyListeners();
  }

  Future<void> deleteJournalEntry(String id) async {
    _journal.removeWhere((e) => e.id == id);
    await _saveJournal();
    notifyListeners();
  }

  Future<void> refreshAll() async {
    if (_isRefreshing) return;
    _isRefreshing = true;
    _lastError = null;
    notifyListeners();

    try {
      final Map<String, Stock> quoteMap = {};

      if (_stocks.isNotEmpty) {
        final liveStocks = await fetchLiveStocks(_stocks);
        for (final s in liveStocks) {
          quoteMap[s.symbol.toUpperCase()] = s;
        }
      }

      try {
        final kse = await fetchKse100Index();
        if (kse != null) {
          _kse100Value = kse.points;
          _kse100ChangePercent = kse.changePercent;
        }
      } catch (_) {
        // Non-fatal if index scrape fails on a given poll.
      }

      if (quoteMap.isNotEmpty) {
        await _applyFetchedQuotes(quoteMap);
      }
      _lastSyncAt = DateTime.now();
    } catch (e) {
      _lastError = e.toString();
    } finally {
      _isRefreshing = false;
      notifyListeners();
    }
  }

  Future<void> _applyFetchedQuotes(Map<String, Stock> quoteMap) async {
    final now = DateTime.now();
    bool alertsMutated = false;

    for (int i = 0; i < _stocks.length; i++) {
      final current = _stocks[i];
      final fetched = quoteMap[current.symbol];
      if (fetched == null) continue;

      final updated = current.copyWith(
        name: fetched.name.isNotEmpty ? fetched.name : current.name,
        currentPrice: fetched.currentPrice > 0
            ? fetched.currentPrice
            : current.currentPrice,
        changePercent: fetched.changePercent,
        lastUpdated: now,
      );
      _stocks[i] = updated;

      if (updated.currentPrice > 0) {
        // 1. Check Watchlist upperTarget
        if (updated.upperTarget != null &&
            updated.currentPrice >= updated.upperTarget!) {
          final key = '${updated.symbol}:upper:${updated.upperTarget}';
          if (_activeCrossingKeys.add(key)) {
            await NotificationService.instance.showAlertNotification(
              id: key.hashCode & 0x7fffffff,
              title: '${updated.symbol} Hit Upper Target',
              body:
              'PKR ${updated.currentPrice.toStringAsFixed(2)} >= ${updated.upperTarget!.toStringAsFixed(2)}',
            );
            _alerts.insert(
              0,
              AlertRule(
                id: '${now.microsecondsSinceEpoch}_u',
                symbol: updated.symbol,
                operator: AlertOperator.gte,
                targetPrice: updated.upperTarget!,
                createdAt: now,
                triggeredAt: now,
                triggeredPrice: updated.currentPrice,
                source: 'upper_target',
              ),
            );
            alertsMutated = true;
          }
        } else {
          _activeCrossingKeys.removeWhere(
                (k) => k.startsWith('${updated.symbol}:upper:'),
          );
        }

        // 2. Check Watchlist lowerTarget
        if (updated.lowerTarget != null &&
            updated.currentPrice <= updated.lowerTarget!) {
          final key = '${updated.symbol}:lower:${updated.lowerTarget}';
          if (_activeCrossingKeys.add(key)) {
            await NotificationService.instance.showAlertNotification(
              id: key.hashCode & 0x7fffffff,
              title: '${updated.symbol} Hit Lower Target',
              body:
              'PKR ${updated.currentPrice.toStringAsFixed(2)} <= ${updated.lowerTarget!.toStringAsFixed(2)}',
            );
            _alerts.insert(
              0,
              AlertRule(
                id: '${now.microsecondsSinceEpoch}_l',
                symbol: updated.symbol,
                operator: AlertOperator.lte,
                targetPrice: updated.lowerTarget!,
                createdAt: now,
                triggeredAt: now,
                triggeredPrice: updated.currentPrice,
                source: 'lower_target',
              ),
            );
            alertsMutated = true;
          }
        } else {
          _activeCrossingKeys.removeWhere(
                (k) => k.startsWith('${updated.symbol}:lower:'),
          );
        }

        // 3. Check custom AlertsScreen rules
        for (int j = 0; j < _alerts.length; j++) {
          final rule = _alerts[j];
          if (rule.isTriggered || rule.symbol != updated.symbol) continue;

          final crossed = rule.operator == AlertOperator.gte
              ? updated.currentPrice >= rule.targetPrice
              : updated.currentPrice <= rule.targetPrice;

          if (crossed) {
            final opLabel = rule.operator == AlertOperator.gte ? '>=' : '<=';
            await NotificationService.instance.showAlertNotification(
              id: rule.id.hashCode & 0x7fffffff,
              title: '${rule.symbol} Alert Triggered',
              body:
              'PKR ${updated.currentPrice.toStringAsFixed(2)} $opLabel ${rule.targetPrice.toStringAsFixed(2)}',
            );
            _alerts[j] = rule.copyWith(
              triggeredAt: now,
              triggeredPrice: updated.currentPrice,
            );
            alertsMutated = true;
          }
        }
      }
    }

    await _saveStocks();
    if (alertsMutated) {
      await _saveAlerts();
    }
  }
}