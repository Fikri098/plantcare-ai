/// Application-level exception with a stable machine code and a display message.
class AppException implements Exception {
  const AppException(this.code, this.message, {this.details});

  final String code;
  final String message;
  final String? details;

  @override
  String toString() => details == null ? '$code: $message' : '$code: $message ($details)';
}

/// Stable error codes used by UI and tests.
class AppErrorCodes {
  AppErrorCodes._();

  static const String unknown = 'unknown';
  static const String notFound = 'not_found';
  static const String validation = 'validation';
  static const String storage = 'storage';
  static const String network = 'network';
  static const String permission = 'permission';
  static const String incompatible = 'incompatible';
  static const String integrity = 'integrity';
  static const String cancelled = 'cancelled';
  static const String unavailable = 'unavailable';
  static const String duplicate = 'duplicate';
  static const String unsupported = 'unsupported';
  static const String quality = 'quality';
}
