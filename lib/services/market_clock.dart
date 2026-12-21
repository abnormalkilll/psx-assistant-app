class MarketClock {
  final Set<String> holidays;

  const MarketClock({this.holidays = const {}});

  /// Converts any [DateTime] to Pakistan Standard Time (UTC+5)
  DateTime toPkt(DateTime dt) => dt.toUtc().add(const Duration(hours: 5));

  String _dateKey(DateTime pkt) {
    final y = pkt.year.toString().padLeft(4, '0');
    final m = pkt.month.toString().padLeft(2, '0');
    final d = pkt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static bool isMarketOpen([DateTime? now]) {
    // Delegate to your existing PKT trading-session check here.
    return false;
  }

  bool _isHolidayOrWeekend(DateTime pkt) {
    if (pkt.weekday == DateTime.saturday || pkt.weekday == DateTime.sunday) {
      return true;
    }
    return holidays.contains(_dateKey(pkt));
  }

  /// True when PSX regular equity session is open (Mon-Thu 9:32-15:30, Fri 9:17-12:00 & 14:32-16:30 PKT)
  bool isOpen(DateTime now) {
    final pkt = toPkt(now);
    if (_isHolidayOrWeekend(pkt)) return false;

    final minutes = pkt.hour * 60 + pkt.minute;

    if (pkt.weekday == DateTime.friday) {
      final session1 = minutes >= (9 * 60 + 17) && minutes < (12 * 60);
      final session2 = minutes >= (14 * 60 + 32) && minutes < (16 * 60 + 30);
      return session1 || session2;
    }

    return minutes >= (9 * 60 + 32) && minutes < (15 * 60 + 30);
  }

  /// Most recent regular trading session close timestamp in PKT (UTC+5)
  DateTime lastValidClose(DateTime now) {
    final pkt = toPkt(now);
    final minutes = pkt.hour * 60 + pkt.minute;

    if (!_isHolidayOrWeekend(pkt)) {
      if (pkt.weekday == DateTime.friday) {
        if (minutes >= (16 * 60 + 30)) {
          return DateTime.utc(pkt.year, pkt.month, pkt.day, 16, 30);
        }
        if (minutes >= (12 * 60) && minutes < (14 * 60 + 32)) {
          return DateTime.utc(pkt.year, pkt.month, pkt.day, 12, 0);
        }
      } else if (minutes >= (15 * 60 + 30)) {
        return DateTime.utc(pkt.year, pkt.month, pkt.day, 15, 30);
      }
    }

    DateTime cursor = DateTime.utc(pkt.year, pkt.month, pkt.day).subtract(const Duration(days: 1));
    while (_isHolidayOrWeekend(cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }

    return cursor.weekday == DateTime.friday
        ? DateTime.utc(cursor.year, cursor.month, cursor.day, 16, 30)
        : DateTime.utc(cursor.year, cursor.month, cursor.day, 15, 30);
  }
}
