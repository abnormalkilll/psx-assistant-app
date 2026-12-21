import 'dart:math';

/// Retail PSX fee & position-sizing calculator.
///
/// One-side fee model:
/// - Brokerage: max(0.15% of trade value, Rs. 0.03 * shares)
/// - Sindh Sales Tax (SST): 16% of brokerage
/// - CDC + NCCPL / exchange levies: 0.015% of trade value
class PsxCalculator {
  static const double brokerageRate = 0.0015; // 0.15%
  static const double minBrokeragePerShare = 0.03; // Rs. 0.03 / share
  static const double sstRateOnBrokerage = 0.16; // 16%
  static const double leviesRate = 0.00015; // 0.015%

  const PsxCalculator._();

  /// Total one-side transaction fee (buy or sell) in PKR.
  static double oneSideFee(double price, int shares) {
    if (price <= 0 || shares <= 0) return 0.0;
    final tradeValue = price * shares;
    final brokerage = max(tradeValue * brokerageRate, shares * minBrokeragePerShare);
    final sst = brokerage * sstRateOnBrokerage;
    final levies = tradeValue * leviesRate;
    return brokerage + sst + levies;
  }

  /// Total round-trip fees (buy fee + sell fee) in PKR.
  static double roundTripFees(double buyPrice, double sellPrice, int shares) {
    if (shares <= 0) return 0.0;
    return oneSideFee(buyPrice, shares) + oneSideFee(sellPrice, shares);
  }

  /// Net PKR profit or loss after both buy-side and sell-side PSX fees.
  static double netPnl(double buyPrice, double currentOrSellPrice, int shares) {
    if (buyPrice <= 0 || currentOrSellPrice <= 0 || shares <= 0) return 0.0;
    final grossPnl = (currentOrSellPrice - buyPrice) * shares;
    final fees = roundTripFees(buyPrice, currentOrSellPrice, shares);
    return grossPnl - fees;
  }

  /// Minimum sell price per share required to break even (`netPnl == 0`)
  /// after accounting for both buy-side and sell-side PSX fees.
  static double trueBreakeven(double buyPrice, int shares) {
    if (buyPrice <= 0 || shares <= 0) return 0.0;

    final buyCostWithFee = (buyPrice * shares) + oneSideFee(buyPrice, shares);

    // Solve sellPrice * shares - oneSideFee(sellPrice, shares) == buyCostWithFee
    // using monotonic bisection because brokerage has a per-share floor.
    double low = buyPrice * 0.95;
    double high = max(buyPrice * 1.15, (buyCostWithFee / shares) * 1.05 + 1.0);

    double netAt(double sellPrice) =>
        (sellPrice * shares) - oneSideFee(sellPrice, shares) - buyCostWithFee;

    while (netAt(high) < 0) {
      high *= 1.5;
    }

    for (int i = 0; i < 64; i++) {
      final mid = (low + high) / 2.0;
      if (netAt(mid) >= 0) {
        high = mid;
      } else {
        low = mid;
      }
    }

    return high;
  }

  /// Maximum whole shares affordable from [buyingPower] after reserving
  /// the buy-side PSX fees.
  static int maxAffordableShares(double buyingPower, double stockPrice) {
    if (buyingPower <= 0 || stockPrice <= 0) return 0;

    int low = 0;
    int high = (buyingPower / stockPrice).floor();

    bool canAfford(int shares) {
      if (shares <= 0) return true;
      return (shares * stockPrice) + oneSideFee(stockPrice, shares) <= buyingPower;
    }

    while (low < high) {
      final mid = ((low + high) + 1) ~/ 2;
      if (canAfford(mid)) {
        low = mid;
      } else {
        high = mid - 1;
      }
    }

    return low;
  }
}