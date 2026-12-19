import 'package:shared_preferences/shared_preferences.dart';

const dailyGoal = 8;

/// Today's glass count, saved on the device.
///
/// The count is stored together with its date, so a count from any other
/// day reads as zero.
class WaterLog {
  WaterLog(this._prefs, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  static const _key = 'water_log';

  final SharedPreferences _prefs;
  final DateTime Function() _now;

  String get _day {
    final now = _now();
    return '${now.year}-${now.month}-${now.day}';
  }

  int get today {
    final parts = _prefs.getString(_key)?.split(':');
    if (parts == null || parts.length != 2 || parts[0] != _day) return 0;
    return int.tryParse(parts[1]) ?? 0;
  }

  /// Adds a glass to today and returns the new count.
  int addGlass() {
    final count = today + 1;
    _prefs.setString(_key, '$_day:$count');
    return count;
  }

  Duration get untilMidnight {
    final now = _now();
    return DateTime(now.year, now.month, now.day + 1).difference(now);
  }
}
