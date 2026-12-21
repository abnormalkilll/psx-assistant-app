import 'package:flutter_test/flutter_test.dart';
import 'package:app_dev/services/market_clock.dart';

void main() {
  const clock = MarketClock(holidays: {'2026-12-25'});

  test('Friday evening (6:00 PM PKT) is closed', () {
    expect(clock.isOpen(DateTime.utc(2026, 12, 18, 13, 0)), isFalse);
    expect(clock.lastValidClose(DateTime.utc(2026, 12, 18, 13, 0)), DateTime.utc(2026, 12, 18, 16, 30));
  });

  test('Saturday is closed and falls back to Friday close', () {
    expect(clock.isOpen(DateTime.utc(2026, 12, 19, 9, 0)), isFalse);
    expect(clock.lastValidClose(DateTime.utc(2026, 12, 19, 9, 0)), DateTime.utc(2026, 12, 18, 16, 30));
  });

  test('Monday morning open session (10:15 AM PKT) is open', () {
    expect(clock.isOpen(DateTime.utc(2026, 12, 21, 5, 15)), isTrue);
  });
}
