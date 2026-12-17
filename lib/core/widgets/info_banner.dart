import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import 'status_chip.dart';

/// Persistent inline message for disclaimers, mock-mode warnings and offline
/// notices. Always renders text so meaning is not colour-dependent.
class InfoBanner extends StatelessWidget {
  const InfoBanner({
    super.key,
    required this.message,
    this.title,
    this.tone = StatusTone.info,
    this.icon,
    this.action,
  });

  const InfoBanner.info({super.key, required this.message, this.title, this.icon, this.action})
      : tone = StatusTone.info;
  const InfoBanner.warning({super.key, required this.message, this.title, this.icon, this.action})
      : tone = StatusTone.warning;
  const InfoBanner.error({super.key, required this.message, this.title, this.icon, this.action})
      : tone = StatusTone.danger;
  const InfoBanner.success({super.key, required this.message, this.title, this.icon, this.action})
      : tone = StatusTone.success;
  const InfoBanner.mock({super.key, required this.message, this.title, this.icon, this.action})
      : tone = StatusTone.mock;

  final String message;
  final String? title;
  final StatusTone tone;
  final IconData? icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final (background, foreground) = _colors(isDark);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: foreground.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon ?? _defaultIcon, size: 20, color: foreground),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(
                    title!,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: foreground,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                ],
                Text(
                  message,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: foreground,
                    height: 1.4,
                  ),
                ),
                if (action != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  action!,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData get _defaultIcon {
    switch (tone) {
      case StatusTone.success:
        return Icons.check_circle_outline;
      case StatusTone.warning:
        return Icons.warning_amber_outlined;
      case StatusTone.danger:
        return Icons.error_outline;
      case StatusTone.mock:
        return Icons.science_outlined;
      case StatusTone.info:
      case StatusTone.neutral:
        return Icons.info_outline;
    }
  }

  (Color, Color) _colors(bool isDark) {
    switch (tone) {
      case StatusTone.success:
        return (
          isDark ? const Color(0xFF16301F) : AppColors.successContainer,
          isDark ? const Color(0xFF8FD6AE) : AppColors.success,
        );
      case StatusTone.warning:
        return (
          isDark ? const Color(0xFF362A10) : AppColors.warningContainer,
          isDark ? const Color(0xFFFFD27A) : AppColors.warning,
        );
      case StatusTone.danger:
        return (
          isDark ? const Color(0xFF411815) : AppColors.dangerContainer,
          isDark ? const Color(0xFFFFB4AB) : AppColors.danger,
        );
      case StatusTone.mock:
        return (
          isDark ? const Color(0xFF2A2140) : AppColors.mockContainer,
          isDark ? const Color(0xFFD3C2F5) : AppColors.mock,
        );
      case StatusTone.info:
        return (
          isDark ? const Color(0xFF142C3A) : AppColors.infoContainer,
          isDark ? const Color(0xFF9ACCF0) : AppColors.info,
        );
      case StatusTone.neutral:
        return (
          themeSurface(isDark),
          themeForeground(isDark),
        );
    }
  }

  Color themeSurface(bool isDark) =>
      isDark ? const Color(0xFF1E2A22) : const Color(0xFFEDF3EA);

  Color themeForeground(bool isDark) =>
      isDark ? const Color(0xFFB3C2B7) : const Color(0xFF4F5D54);
}
