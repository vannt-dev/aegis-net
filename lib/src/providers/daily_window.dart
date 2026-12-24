/// A time of day that repeats every day, in minutes since midnight. The end
/// is not part of it, and it may run past midnight (22:00 to 06:00).
class DailyWindow {
  static const int minutesPerDay = 24 * 60;

  final int start;
  final int end;

  const DailyWindow(this.start, this.end);

  /// A window that ends when it starts holds no time at all.
  bool get isEmpty => start == end;

  bool get _overnight => start > end;

  static int _minuteOf(DateTime at) => at.hour * 60 + at.minute;

  bool contains(DateTime at) => containsMinute(_minuteOf(at));

  bool containsMinute(int minute) => _overnight
      ? minute >= start || minute < end
      : minute >= start && minute < end;

  /// When the window that [at] is in ends: today, or tomorrow for the evening
  /// half of one that runs past midnight.
  DateTime endAfter(DateTime at) {
    final days = _overnight && _minuteOf(at) >= start ? 1 : 0;
    return DateTime(at.year, at.month, at.day + days, end ~/ 60, end % 60);
  }

  /// `1020-1140`, the form kept in preferences.
  String encode() => '$start-$end';

  static final _stored = RegExp(r'^(\d{1,4})-(\d{1,4})$');

  /// What [encode] wrote, or null for anything else.
  static DailyWindow? parse(String text) {
    final match = _stored.firstMatch(text);
    if (match == null) return null;
    final start = int.parse(match.group(1)!);
    final end = int.parse(match.group(2)!);
    if (start >= minutesPerDay || end >= minutesPerDay) return null;
    return DailyWindow(start, end);
  }

  @override
  bool operator ==(Object other) =>
      other is DailyWindow && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => encode();
}
