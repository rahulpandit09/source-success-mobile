import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_status_badge.dart';

/// Clearly labelled foundation screen for academic modules whose backend
/// APIs are not yet exposed in the OpenAPI specification.
class ModuleFoundationScreen extends StatelessWidget {
  final String title;
  final String route;
  final IconData icon;
  final String description;
  final VoidCallback? onBackToDashboard;

  const ModuleFoundationScreen({
    super.key,
    required this.title,
    required this.route,
    required this.icon,
    required this.description,
    this.onBackToDashboard,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: AppCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: colors.infoBackground,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 40, color: colors.primary),
                ),
                const SizedBox(height: 16),
                const AppStatusBadge(
                  label: 'Backend API Pending',
                  tone: StatusBadgeTone.warning,
                ),
                const SizedBox(height: 14),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceMuted,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Route: $route',
                    style: TextStyle(
                      fontSize: 12,
                      fontFamily: 'JetBrainsMono',
                      color: colors.textSecondary,
                    ),
                  ),
                ),
                if (onBackToDashboard != null) ...[
                  const SizedBox(height: 20),
                  OutlinedButton.icon(
                    onPressed: onBackToDashboard,
                    icon: const Icon(Icons.home_outlined),
                    label: const Text('Back to Dashboard'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
