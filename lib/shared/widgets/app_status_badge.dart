import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

enum StatusBadgeTone { info, success, warning, error, neutral }

class AppStatusBadge extends StatelessWidget {
  final String label;
  final StatusBadgeTone tone;

  const AppStatusBadge({
    super.key,
    required this.label,
    this.tone = StatusBadgeTone.info,
  });

  const AppStatusBadge.active({super.key, this.label = 'Active'})
    : tone = StatusBadgeTone.success;

  const AppStatusBadge.inactive({super.key, this.label = 'Inactive'})
    : tone = StatusBadgeTone.error;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      StatusBadgeTone.success => (
        AppColors.successBackground,
        AppColors.success,
      ),
      StatusBadgeTone.warning => (
        AppColors.warningBackground,
        AppColors.warning,
      ),
      StatusBadgeTone.error => (
        AppColors.error.withValues(alpha: 0.12),
        AppColors.error,
      ),
      StatusBadgeTone.neutral => (
        AppColors.surfaceMuted,
        AppColors.textSecondary,
      ),
      StatusBadgeTone.info => (AppColors.infoBackground, AppColors.primary),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}
