import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class Fmt {
  static String date(DateTime? d) => d == null ? '-' : DateFormat('d MMM yyyy', 'id_ID').format(d);
  static String dayDate(DateTime d) => DateFormat('EEE, d MMM yyyy', 'id_ID').format(d);
  static String hm(Duration d) =>
      '${d.inHours.toString().padLeft(2, '0')}:${(d.inMinutes % 60).toString().padLeft(2, '0')}';
  static String dateLong(DateTime d) => DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(d);
  static String dayShort(DateTime d) => DateFormat('EEE', 'id_ID').format(d);
  static String monthYear(DateTime d) => DateFormat('MMMM yyyy', 'id_ID').format(d);
  static String time(DateTime? d) => d == null ? '--:--' : DateFormat('HH:mm').format(d);
  static String dateTime(DateTime? d) => d == null ? '-' : DateFormat('d MMM yyyy, HH:mm', 'id_ID').format(d);
  static String iso(DateTime d) => DateFormat('yyyy-MM-dd').format(d);
  static String tod(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  static TimeOfDay? parseTod(String? s) {
    if (s == null || s.length < 5) return null;
    final p = s.split(':');
    final h = int.tryParse(p[0]);
    final m = int.tryParse(p[1]);
    if (h == null || m == null) return null;
    return TimeOfDay(hour: h, minute: m);
  }

  static String range(DateTime a, DateTime b) =>
      DateUtils.isSameDay(a, b) ? date(a) : '${date(a)} – ${date(b)}';

  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
  }

  static String bytes(int b) {
    if (b < 1024) return '$b B';
    if (b < 1024 * 1024) return '${(b / 1024).toStringAsFixed(0)} KB';
    return '${(b / 1024 / 1024).toStringAsFixed(1)} MB';
  }

  static String relative(DateTime? d) {
    if (d == null) return '';
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    if (diff.inDays < 7) return '${diff.inDays} hari lalu';
    return date(d);
  }

  static String greeting() {
    final h = DateTime.now().hour;
    if (h < 11) return 'Selamat pagi';
    if (h < 15) return 'Selamat siang';
    if (h < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  static String humanize(String s) =>
      s.split('_').map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1)).join(' ');
}
