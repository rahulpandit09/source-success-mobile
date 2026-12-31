import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';

class AppLogo extends StatelessWidget {
  final double size;

  const AppLogo({super.key, this.size = 120});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      height: size,
      width: size,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colors.logoBackground,
        shape: BoxShape.circle,
      ),
      child: ClipOval(
        child: Image.asset(AppConstants.appLogo, fit: BoxFit.contain),
      ),
    );
  }
}
