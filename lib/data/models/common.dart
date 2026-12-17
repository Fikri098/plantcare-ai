DateTime? parseDateOrNull(Object? value) {
  if (value is String && value.isNotEmpty) {
    return DateTime.tryParse(value)?.toLocal();
  }
  return null;
}

DateTime parseDate(Object? value, {DateTime? fallback}) {
  return parseDateOrNull(value) ?? fallback ?? DateTime.fromMillisecondsSinceEpoch(0);
}

/// Persist timestamps in UTC ISO-8601 for stable ordering.
String dateToDb(DateTime? value) => (value ?? DateTime.now()).toUtc().toIso8601String();

String? dateToDbOrNull(DateTime? value) => value?.toUtc().toIso8601String();

List<String> parseStringList(Object? value) {
  if (value is List) {
    return value.whereType<String>().toList(growable: false);
  }
  return const [];
}

int parseBoolInt(bool value) => value ? 1 : 0;
