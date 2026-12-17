import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

/// Locale-aware formatting helpers. Call [Formatters.ensureLocalized] once at
/// bootstrap before formatting dates with the Indonesian locale.
class Formatters {
  Formatters._();

  static bool _localized = false;

  static Future<void> ensureLocalized() async {
    if (_localized) return;
    await initializeDateFormatting('id_ID');
    _localized = true;
  }

  static final DateFormat _dateTime = DateFormat('d MMM yyyy, HH:mm', 'id_ID');
  static final DateFormat _date = DateFormat('d MMM yyyy', 'id_ID');
  static final DateFormat _dateCompact = DateFormat('d MMM yyyy', 'id_ID');
  static final DateFormat _fileStamp = DateFormat('yyyyMMdd_HHmmss');

  static String dateTime(DateTime value) => _dateTime.format(value.toLocal());
  static String date(DateTime value) => _date.format(value.toLocal());
  static String dateCompact(DateTime value) => _dateCompact.format(value.toLocal());
  static String fileStamp(DateTime value) => _fileStamp.format(value.toLocal());

  static String bytes(int value) {
    if (value < 1024) return '$value B';
    final kb = value / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
    final mb = kb / 1024;
    if (mb < 1024) return '${mb.toStringAsFixed(1)} MB';
    final gb = mb / 1024;
    return '${gb.toStringAsFixed(2)} GB';
  }

  static String percent(double value) =>
      '${(value.clamp(0, 1) * 100).toStringAsFixed(1)}%';

  static String relativeDay(DateTime value) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(value.year, value.month, value.day);
    final diff = day.difference(today).inDays;
    if (diff == 0) return 'Hari ini';
    if (diff == 1) return 'Besok';
    if (diff == -1) return 'Kemarin';
    if (diff > 1 && diff < 7) return 'Dalam $diff hari';
    if (diff < -1 && diff > -7) return '${diff.abs()} hari lalu';
    return date(value);
  }
}
