class Stock {
  final String symbol;
  final String name;
  final double price;
  final double dailyChangePercent;
  final double? avgBuyPrice;
  final double? lowerTarget;
  final double? upperTarget;

  const Stock({
    required this.symbol,
    required this.name,
    required this.price,
    required this.dailyChangePercent,
    this.avgBuyPrice,
    this.lowerTarget,
    this.upperTarget,
  });

  double get changePercent {
    if (avgBuyPrice != null && avgBuyPrice! > 0 && price > 0) {
      return ((price - avgBuyPrice!) / avgBuyPrice!) * 100;
    }
    return dailyChangePercent;
  }

  bool get isUp => changePercent >= 0;

  Stock copyWith({
    String? name,
    double? price,
    double? dailyChangePercent,
    double? avgBuyPrice,
    bool clearAvgBuy = false,
    double? lowerTarget,
    bool clearLowerTarget = false,
    double? upperTarget,
    bool clearUpperTarget = false,
  }) {
    return Stock(
      symbol: symbol,
      name: name ?? this.name,
      price: price ?? this.price,
      dailyChangePercent: dailyChangePercent ?? this.dailyChangePercent,
      avgBuyPrice: clearAvgBuy ? null : (avgBuyPrice ?? this.avgBuyPrice),
      lowerTarget: clearLowerTarget ? null : (lowerTarget ?? this.lowerTarget),
      upperTarget: clearUpperTarget ? null : (upperTarget ?? this.upperTarget),
    );
  }

  Map<String, dynamic> toJson() => {
    'symbol': symbol,
    'name': name,
    'price': price,
    'dailyChangePercent': dailyChangePercent,
    'avgBuyPrice': avgBuyPrice,
    'lowerTarget': lowerTarget,
    'upperTarget': upperTarget,
  };

  factory Stock.fromJson(Map<String, dynamic> json) => Stock(
    symbol: json['symbol'] as String,
    name: (json['name'] as String?) ?? json['symbol'] as String,
    price: (json['price'] as num?)?.toDouble() ?? 0.0,
    dailyChangePercent: (json['dailyChangePercent'] as num?)?.toDouble() ?? 0.0,
    avgBuyPrice: (json['avgBuyPrice'] as num?)?.toDouble(),
    lowerTarget: (json['lowerTarget'] as num?)?.toDouble(),
    upperTarget: (json['upperTarget'] as num?)?.toDouble(),
  );
}
