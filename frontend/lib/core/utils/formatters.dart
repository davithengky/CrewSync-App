import 'package:intl/intl.dart';

abstract final class Formatters {
  static final DateFormat _date = DateFormat('d MMM yyyy', 'id_ID');
  static final DateFormat _dateLong = DateFormat('EEEE, d MMMM yyyy', 'id_ID');
  static final DateFormat _time = DateFormat('HH:mm', 'id_ID');
  static final DateFormat _dateTime = DateFormat('d MMM yyyy, HH:mm', 'id_ID');

  static String date(DateTime? value, {String fallback = '-'}) =>
      value == null ? fallback : _date.format(value);

  static String dateLong(DateTime? value, {String fallback = '-'}) =>
      value == null ? fallback : _dateLong.format(value);

  static String time(DateTime? value, {String fallback = '-'}) =>
      value == null ? fallback : _time.format(value);

  static String dateTime(DateTime? value, {String fallback = '-'}) =>
      value == null ? fallback : _dateTime.format(value);

  static String timeRange(DateTime? start, DateTime? end) {
    if (start == null || end == null) return '-';
    return '${_time.format(start)} - ${_time.format(end)}';
  }

  static String greeting(DateTime now) {
    final hour = now.hour;
    if (hour < 11) return 'Selamat pagi';
    if (hour < 15) return 'Selamat siang';
    if (hour < 19) return 'Selamat sore';
    return 'Selamat malam';
  }

  static String initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  static String titleCase(String value) {
    if (value.isEmpty) return value;
    return value
        .split('_')
        .map(
          (word) => word.isEmpty
              ? word
              : '${word[0].toUpperCase()}${word.substring(1)}',
        )
        .join(' ');
  }
}
