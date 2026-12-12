import 'package:flutter_test/flutter_test.dart';
import 'package:wildfire/core/format/time_format.dart';

void main() {
  final now = DateTime(2026, 12, 12, 20, 30);

  group('formatDayHeader', () {
    test('today and yesterday by calendar day, not by 24 hours', () {
      expect(formatDayHeader(DateTime(2026, 12, 12, 0, 5), now: now), 'Today');
      // 21 saat önce ama dünkü tarih → Yesterday
      expect(formatDayHeader(DateTime(2026, 12, 11, 23, 50), now: now), 'Yesterday');
    });

    test('older days show the date, other years add the year', () {
      expect(formatDayHeader(DateTime(2026, 12, 1, 21, 32), now: now), '01 Dec');
      expect(formatDayHeader(DateTime(2025, 12, 1, 21, 32), now: now), '01 Dec 2025');
    });
  });

  test('formatAgoShort', () {
    expect(formatAgoShort(now.subtract(const Duration(seconds: 20)), now: now), 'just now');
    expect(formatAgoShort(now.subtract(const Duration(minutes: 5)), now: now), '5m ago');
    expect(formatAgoShort(now.subtract(const Duration(hours: 3)), now: now), '3h ago');
    expect(formatAgoShort(DateTime(2026, 12, 1, 21, 32), now: now), '10d ago');
  });

  test('formatTime pads hours and minutes', () {
    expect(formatTime(DateTime(2026, 12, 1, 7, 5)), '07:05');
  });
}
