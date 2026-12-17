import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';

enum StatusTone { neutral, success, warning, danger, info, mock }

/// Text + colour status indicator. Never relies on colour alone: the label is
/// always present.
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    this.tone = StatusTone.neutral,
    this.icon,
  });

  const StatusChip.success(this.label, {super.key, this.icon}) : tone = StatusTone.success;
  const StatusChip.warning(this.label, {super.key, this.icon}) : tone = StatusTone.warning;
  const StatusChip.danger(this.label, {super.key, this.icon}) : tone = StatusTone.danger;
  const StatusChip.info(this.label, {super.key, this.icon}) : tone = StatusTone.info;
  const StatusChip.mock(this.label, {super.key, this.icon}) : tone = StatusTone.mock;

  final String label;
  final StatusTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final (background, foreground) = _colors(isDark);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: AppSpacing.xs),
          ],
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  (Color, Color) _colors(bool isDark) {
    switch (tone) {
      case StatusTone.success:
        return (
          isDark ? const Color(0xFF1D3A2A) : AppColors.successContainer,
          isDark ? const Color(0xFF8FD6AE) : AppColors.success,
        );
      case StatusTone.warning:
        return (
          isDark ? const Color(0xFF3D2F12) : AppColors.warningContainer,
          isDark ? const Color(0xFFFFD27A) : AppColors.warning,
        );
      case StatusTone.danger:
        return (
          isDark ? const Color(0xFF4A1D1A) : AppColors.dangerContainer,
          isDark ? const Color(0xFFFFB4AB) : AppColors.danger,
        );
      case StatusTone.info:
        return (
          isDark ? const Color(0xFF16303F) : AppColors.infoContainer,
          isDark ? const Color(0xFF9ACCF0) : AppColors.info,
        );
      case StatusTone.mock:
        return (
          isDark ? const Color(0xFF2C2340) : AppColors.mockContainer,
          isDark ? const Color(0xFFD3C2F5) : AppColors.mock,
        );
      case StatusTone.neutral:
        final scheme = ThemeData(brightness: isDark ? Brightness.dark : Brightness.light).colorScheme;
        return (
          scheme.surfaceContainerHighest,
          scheme.onSurfaceVariant,
        );
    }
  }
}
