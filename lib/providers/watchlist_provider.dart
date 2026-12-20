import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_dev/models/dummy_data.dart';
import 'package:app_dev/models/stock.dart';
import 'package:app_dev/services/market_clock.dart';

class WatchlistProvider extends ChangeNotifier {
  static const String _storageKey = 'saved_watchlist_v2';
  final MarketClock marketClock = const MarketClock();

  List<Stock> _stocks = [];
  bool _isInitialLoading = true;
  Timer? _timer;

  List<Stock> get stocks => List.unmodifiable(_stocks);
  bool get isInitialLoading => _isInitialLoading;
  bool get isMarketOpen => marketClock.isOpen(DateTime.now());

  WatchlistProvider() {
    _init();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final savedJsonList = prefs.getStringList(_storageKey) ?? [];

    _stocks = savedJsonList
        .map((item) => Stock.fromJson(jsonDecode(item) as Map<String, dynamic>))
        .toList();
    _isInitialLoading = false;
    notifyListeners();

    if (_stocks.isNotEmpty) {
      await refreshPrices();
    }

    _timer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (isMarketOpen && _stocks.isNotEmpty) {
        refreshPrices();
      }
    });
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _storageKey,
      _stocks.map((s) => jsonEncode(s.toJson())).toList(),
    );
  }

  Future<void> refreshPrices() async {
    if (_stocks.isEmpty) return;
    _stocks = await fetchLiveStocks(_stocks);
    notifyListeners();
    await _save();
  }

  Future<String?> addStock(String rawSymbol, {double? avgBuy}) async {
    final symbol = rawSymbol.trim().toUpperCase();
    if (symbol.isEmpty) return 'Enter a symbol';
    if (_stocks.any((s) => s.symbol == symbol)) {
      return '$symbol is already in your watchlist';
    }

    final fetched = await fetchSingleStock(
      symbol,
      avgBuyPrice: (avgBuy != null && avgBuy > 0) ? avgBuy : null,
    );
    if (fetched == null) return 'Symbol "$symbol" not found on PSX';

    _stocks.add(fetched);
    notifyListeners();
    await _save();
    return null;
  }

  Future<void> updateStockSettings(
      int index, {
        double? avgBuy,
        double? lowerTarget,
        double? upperTarget,
      }) async {
    _stocks[index] = _stocks[index].copyWith(
      avgBuyPrice: avgBuy,
      clearAvgBuy: avgBuy == null,
      lowerTarget: lowerTarget,
      clearLowerTarget: lowerTarget == null,
      upperTarget: upperTarget,
      clearUpperTarget: upperTarget == null,
    );
    notifyListeners();
    await _save();
  }

  Future<Stock> removeAt(int index) async {
    final removed = _stocks.removeAt(index);
    notifyListeners();
    await _save();
    return removed;
  }

  Future<void> insertAt(int index, Stock stock) async {
    _stocks.insert(index, stock);
    notifyListeners();
    await _save();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
