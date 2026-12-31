import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_colors.dart';

class AppAvatar extends StatelessWidget {
  final String name;
  final String? imageUrl;
  final AppConfig config;
  final double radius;

  const AppAvatar({
    super.key,
    required this.name,
    required this.config,
    this.imageUrl,
    this.radius = 24,
  });

  String get _initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final resolvedUrl = config.resolveMediaUrl(imageUrl);

    if (resolvedUrl == null) {
      return _buildFallback(context);
    }

    return SizedBox(
      width: radius * 2,
      height: radius * 2,
      child: ClipOval(
        child: Image.network(
          resolvedUrl,
          fit: BoxFit.cover,
          // Do not attach authentication tokens to image fetches or external URLs.
          errorBuilder: (_, _, _) => _buildFallback(context),
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return _buildFallback(context);
          },
        ),
      ),
    );
  }

  Widget _buildFallback(BuildContext context) {
    final colors = context.appColors;
    return CircleAvatar(
      radius: radius,
      backgroundColor: colors.infoBackground,
      child: Text(
        _initials,
        style: TextStyle(
          fontSize: radius * 0.72,
          fontWeight: FontWeight.w700,
          color: colors.primary,
        ),
      ),
    );
  }
}
