class Stock {
  final String symbol;
  final String name;
  final double price;
  final double dailyChangePercent;
  final double? avgBuyPrice;

  const Stock({
    required this.symbol,
    required this.name,
    required this.price,
    required this.dailyChangePercent,
    this.avgBuyPrice,
  });

  /// Uses your profit/loss % from avgBuyPrice if set; otherwise uses PSX daily % change
  double get changePercent {
    if (avgBuyPrice != null && avgBuyPrice! > 0 && price > 0) {
      return ((price - avgBuyPrice!) / avgBuyPrice!) * 100;
    }
    return dailyChangePercent;
  }

  bool get isUp => changePercent >= 0;

  Map<String, dynamic> toJson() => {
    'symbol': symbol,
    'name': name,
    'price': price,
    'dailyChangePercent': dailyChangePercent,
    'avgBuyPrice': avgBuyPrice,
  };

  factory Stock.fromJson(Map<String, dynamic> json) => Stock(
    symbol: json['symbol'] as String,
    name: (json['name'] as String?) ?? json['symbol'] as String,
    price: (json['price'] as num?)?.toDouble() ?? 0.0,
    dailyChangePercent: (json['dailyChangePercent'] as num?)?.toDouble() ?? 0.0,
    avgBuyPrice: (json['avgBuyPrice'] as num?)?.toDouble(),
  );
}
