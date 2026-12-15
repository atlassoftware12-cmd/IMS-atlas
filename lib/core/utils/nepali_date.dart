import 'package:atlasims/core/di/injection.dart';
import 'package:atlasims/core/storage/preferences_service.dart';
import 'package:intl/intl.dart';
import 'package:nepali_utils/nepali_utils.dart';

/// Dates in Bikram Sambat (BS), the calendar shops in Nepal use, next to
/// the English (AD) date. Turned on or off in Settings.
abstract final class NepaliDate {
  static bool get enabled => !sl.isRegistered<PreferencesService>() ||
      sl<PreferencesService>().getShowNepaliDate();

  /// e.g. 2083-08-29 BS
  static String bs(DateTime d) =>
      '${d.toNepaliDateTime().format('yyyy-MM-dd')} BS';

  /// e.g. 29 Mangsir 2083
  static String bsLong(DateTime d) =>
      d.toNepaliDateTime().format('d MMMM yyyy');

  /// AD date and, when enabled, the BS date: "2026-12-15 (2083-08-29 BS)".
  static String both(DateTime d, {bool withTime = false}) {
    final ad = DateFormat(withTime ? 'yyyy-MM-dd hh:mm a' : 'yyyy-MM-dd')
        .format(d);
    return enabled ? '$ad (${bs(d)})' : ad;
  }
}
