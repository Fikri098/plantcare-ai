import 'package:material_ui/material_ui.dart';

/// Semantic colour palette. Components must use these (or the theme colour
/// scheme) rather than scattering raw hex values.
class AppColors {
  AppColors._();

  static const Color seed = Color(0xFF2E6B4F);

  static const Color leaf = Color(0xFF2E6B4F);
  static const Color leafDark = Color(0xFF1C4532);
  static const Color leafLight = Color(0xFFCDEBD8);
  static const Color earth = Color(0xFF7A5C3E);
  static const Color harvest = Color(0xFFB7791F);

  static const Color backgroundLight = Color(0xFFF7FAF5);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceMutedLight = Color(0xFFEDF3EA);
  static const Color borderLight = Color(0xFFDCE5D8);

  static const Color backgroundDark = Color(0xFF0E1511);
  static const Color surfaceDark = Color(0xFF16201A);
  static const Color surfaceMutedDark = Color(0xFF1F2C24);
  static const Color borderDark = Color(0xFF2C3A31);

  static const Color textPrimaryLight = Color(0xFF18211B);
  static const Color textSecondaryLight = Color(0xFF4F5D54);
  static const Color textPrimaryDark = Color(0xFFE8F0E9);
  static const Color textSecondaryDark = Color(0xFFB3C2B7);

  static const Color success = Color(0xFF1E7B45);
  static const Color successContainer = Color(0xFFD7F2E0);
  static const Color warning = Color(0xFF8A5A00);
  static const Color warningContainer = Color(0xFFFFF0CC);
  static const Color danger = Color(0xFFB3261E);
  static const Color dangerContainer = Color(0xFFFADAD8);
  static const Color info = Color(0xFF1F5F8B);
  static const Color infoContainer = Color(0xFFD8EBF8);
  static const Color mock = Color(0xFF6B4FA1);
  static const Color mockContainer = Color(0xFFEDE4FB);
}
