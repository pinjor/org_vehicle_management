import 'package:intl/intl.dart';

/// Display helpers aligned with web WhenRail / WhenStamp (Asia/Dhaka-friendly).
class WhenFormat {
  static final _date = DateFormat('d MMM');
  static final _time = DateFormat('h:mm a');
  static final _weekday = DateFormat('EEEE');

  static DateTime? parse(String? iso) {
    if (iso == null || iso.isEmpty) return null;
    return DateTime.tryParse(iso)?.toLocal();
  }

  static String dateTime(String? iso) {
    final d = parse(iso);
    if (d == null) return '—';
    return '${_date.format(d)} · ${_time.format(d)}';
  }

  static String timeOnly(String? iso) {
    final d = parse(iso);
    if (d == null) return '—';
    return _time.format(d);
  }

  static String weekday(String? iso) {
    final d = parse(iso);
    if (d == null) return '';
    return _weekday.format(d);
  }

  /// Calendar-day countdown — Today / Tomorrow / N days left / N days ago.
  static String daysLeft(String? iso) {
    final d = parse(iso);
    if (d == null) return '';
    final now = DateTime.now();
    final a = DateTime(d.year, d.month, d.day);
    final b = DateTime(now.year, now.month, now.day);
    final days = a.difference(b).inDays;
    if (days == 0) return 'Today';
    if (days == 1) return 'Tomorrow';
    if (days == -1) return 'Yesterday';
    if (days > 1) return '$days days left';
    return '${-days} days ago';
  }

  static String relative(String? iso) {
    final d = parse(iso);
    if (d == null) return '';
    final diff = d.difference(DateTime.now());
    final mins = diff.inMinutes;
    if (mins.abs() < 1) return 'now';
    if (mins > 0 && mins < 60) return 'in $mins min';
    if (mins < 0 && mins > -60) return '${-mins} min ago';
    final hours = diff.inHours;
    if (hours > 0 && hours < 24) return 'in $hours h';
    if (hours < 0 && hours > -24) return '${-hours} h ago';
    final days = diff.inDays;
    if (days > 0) return 'in $days d';
    if (days < 0) return '${-days} d ago';
    return '';
  }

  static String rail(String? iso) {
    final d = parse(iso);
    if (d == null) return '—';
    final days = daysLeft(iso);
    return '${_weekday.format(d)}\n${_date.format(d)}\n${_time.format(d)}${days.isEmpty ? '' : '\n$days'}';
  }
}
