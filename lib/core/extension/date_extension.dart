import 'package:intl/intl.dart';

/// Date formatting helpers for invoices, stock movements, and reports.
extension DateExtension on DateTime {
  static final DateFormat _dateFormat = DateFormat('yyyy-MM-dd');
  static final DateFormat _dateTimeFormat = DateFormat('yyyy-MM-dd HH:mm');
  static final DateFormat _shortTimeFormat = DateFormat('hh:mm a');

  String get formattedDate => _dateFormat.format(this);
  String get formattedDateTime => _dateTimeFormat.format(this);
  String get formattedTime => _shortTimeFormat.format(this);
}
