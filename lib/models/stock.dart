import '../services/psx_calculator.dart';

/// Represents either a watch-only ticker or a live PSX holding.
class Stock {
  final String symbol;
  final String name;
  final double currentPrice;
  final double changePercent;
  final double? avgBuyPrice;
  final int shares;
  final double? lowerTarget;
  final double? upperTarget;
  final DateTime? lastUpdated;

  const Stock({
    required this.symbol,
    this.name = '',
    this.currentPrice = 0.0,
    this.changePercent = 0.0,
    this.avgBuyPrice,
    this.shares = 0,
    this.lowerTarget,
    this.upperTarget,
    this.lastUpdated,
  });

  /// True when the user owns shares and has a valid average buy price.
  bool get isHolding =>
      shares > 0 && avgBuyPrice != null && avgBuyPrice! > 0;

  /// Current gross market value of the holding in PKR.
  double get marketValue => isHolding ? currentPrice * shares : 0.0;

  /// Gross cost basis before fees in PKR.
  double get costBasis => isHolding ? avgBuyPrice! * shares : 0.0;

  /// Raw percentage change vs. average buy price (before fees).
  double? get holdingPnlPercent {
    if (!isHolding || currentPrice <= 0) return null;
    return ((currentPrice - avgBuyPrice!) / avgBuyPrice!) * 100.0;
  }

  /// Minimum sell price per share to break even after round-trip PSX fees.
  double? get trueBreakevenPrice {
    if (!isHolding) return null;
    return PsxCalculator.trueBreakeven(avgBuyPrice!, shares);
  }

  /// Net PKR profit/loss after round-trip PSX fees at [currentPrice].
  double? get netPnlPkr {
    if (!isHolding || currentPrice <= 0) return null;
    return PsxCalculator.netPnl(avgBuyPrice!, currentPrice, shares);
  }

  /// Net P&L percentage relative to cost basis + buy fee.
  double? get netPnlPercent {
    final pnl = netPnlPkr;
    if (pnl == null || !isHolding) return null;
    final totalBuyOutlay = costBasis + PsxCalculator.oneSideFee(avgBuyPrice!, shares);
    if (totalBuyOutlay <= 0) return null;
    return (pnl / totalBuyOutlay) * 100.0;
  }

  bool get lowerTargetHit =>
      lowerTarget != null && currentPrice > 0 && currentPrice <= lowerTarget!;

  bool get upperTargetHit =>
      upperTarget != null && currentPrice > 0 && currentPrice >= upperTarget!;

  Stock copyWith({
    String? symbol,
    String? name,
    double? currentPrice,
    double? changePercent,
    double? avgBuyPrice,
    bool clearAvgBuyPrice = false,
    int? shares,
    double? lowerTarget,
    bool clearLowerTarget = false,
    double? upperTarget,
    bool clearUpperTarget = false,
    DateTime? lastUpdated,
  }) {
    return Stock(
      symbol: symbol ?? this.symbol,
      name: name ?? this.name,
      currentPrice: currentPrice ?? this.currentPrice,
      changePercent: changePercent ?? this.changePercent,
      avgBuyPrice: clearAvgBuyPrice ? null : (avgBuyPrice ?? this.avgBuyPrice),
      shares: shares ?? this.shares,
      lowerTarget: clearLowerTarget ? null : (lowerTarget ?? this.lowerTarget),
      upperTarget: clearUpperTarget ? null : (upperTarget ?? this.upperTarget),
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'symbol': symbol,
      'name': name,
      'currentPrice': currentPrice,
      'changePercent': changePercent,
      'avgBuyPrice': avgBuyPrice,
      'shares': shares,
      'lowerTarget': lowerTarget,
      'upperTarget': upperTarget,
      'lastUpdated': lastUpdated?.toIso8601String(),
    };
  }

  factory Stock.fromJson(Map<String, dynamic> json) {
    return Stock(
      symbol: (json['symbol'] as String? ?? '').toUpperCase().trim(),
      name: json['name'] as String? ?? '',
      currentPrice: (json['currentPrice'] as num?)?.toDouble() ?? 0.0,
      changePercent: (json['changePercent'] as num?)?.toDouble() ?? 0.0,
      avgBuyPrice: (json['avgBuyPrice'] as num?)?.toDouble(),
      shares: (json['shares'] as num?)?.toInt() ?? 0,
      lowerTarget: (json['lowerTarget'] as num?)?.toDouble(),
      upperTarget: (json['upperTarget'] as num?)?.toDouble(),
      lastUpdated: json['lastUpdated'] != null
          ? DateTime.tryParse(json['lastUpdated'] as String)
          : null,
    );
  }
}