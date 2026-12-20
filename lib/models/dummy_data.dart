import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:app_dev/models/stock.dart';

/// Fetches live price, daily % change, and company name for a single PSX symbol,
/// while preserving any user-entered [avgBuyPrice].
Future<Stock?> fetchSingleStock(
    String symbol, {
      Stock? fallback,
      double? avgBuyPrice,
    }) async {
  const String psxHost = 'dps.' 'psx.com.pk';
  const headers = {
    'User-Agent': 'Mozilla/5.0',
    'Accept': 'text/html',
  };

  final cleanSymbol = symbol.trim().toUpperCase();
  final effectiveAvgBuy = avgBuyPrice ?? fallback?.avgBuyPrice;

  try {
    final uri = Uri.https(psxHost, '/company/$cleanSymbol');
    final response = await http.get(uri, headers: headers);

    if (response.statusCode == 200) {
      final html = response.body;

      final priceMatch = RegExp(
        r'quote__close[^>]*>\s*(?:Rs\.?\s*)?([0-9,]+\.?[0-9]*)',
        caseSensitive: false,
      ).firstMatch(html);

      final percentMatch = RegExp(
        r'quote__change__per[^>]*>\s*\(?([+-]?[0-9]+\.?[0-9]*)\s*%?\)?',
        caseSensitive: false,
      ).firstMatch(html);

      final nameMatch = RegExp(
        r'quote__name[^>]*>([^<]+)',
        caseSensitive: false,
      ).firstMatch(html);

      if (priceMatch != null) {
        final cleanPrice = priceMatch.group(1)!.replaceAll(',', '');
        final livePrice = double.tryParse(cleanPrice);

        double dailyChange = fallback?.dailyChangePercent ?? 0.0;
        if (percentMatch != null) {
          dailyChange = double.tryParse(percentMatch.group(1)!) ?? dailyChange;
        }

        String companyName = fallback?.name ?? cleanSymbol;
        if (nameMatch != null && nameMatch.group(1)!.trim().isNotEmpty) {
          companyName = nameMatch.group(1)!.trim();
        }

        if (livePrice != null) {
          return Stock(
            symbol: cleanSymbol,
            name: companyName,
            price: double.parse(livePrice.toStringAsFixed(2)),
            dailyChangePercent: double.parse(dailyChange.toStringAsFixed(2)),
            avgBuyPrice: effectiveAvgBuy,
          );
        }
      }
    }
  } catch (e) {
    debugPrint('PSX fetch error for $cleanSymbol: $e');
  }
  return fallback;
}

/// Refreshes all stocks currently in the user's watchlist
Future<List<Stock>> fetchLiveStocks(List<Stock> currentList) async {
  return Future.wait(
    currentList.map((stock) async {
      final updated = await fetchSingleStock(
        stock.symbol,
        fallback: stock,
        avgBuyPrice: stock.avgBuyPrice,
      );
      return updated ?? stock;
    }),
  );
}
