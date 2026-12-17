import 'dart:developer' as developer;

/// Minimal logger. Never log secrets, tokens, or full file contents.
///
/// In release builds only warnings and errors are emitted by the platform.
class AppLogger {
  AppLogger._();

  static const String _name = 'PlantCareAI';

  static void debug(String message, {String? tag}) {
    developer.log(message, name: tag == null ? _name : '$_name.$tag');
  }

  static void info(String message, {String? tag}) {
    developer.log(message, name: tag == null ? _name : '$_name.$tag');
  }

  static void warn(String message, {String? tag, Object? error}) {
    developer.log(
      message,
      name: tag == null ? _name : '$_name.$tag',
      error: error,
    );
  }

  static void error(String message, {String? tag, Object? error, StackTrace? stackTrace}) {
    developer.log(
      message,
      name: tag == null ? _name : '$_name.$tag',
      error: error,
      stackTrace: stackTrace,
    );
  }
}
