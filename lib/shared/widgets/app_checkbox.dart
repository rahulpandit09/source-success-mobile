import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

class AppCheckbox extends StatelessWidget {
  final bool value;
  final String label;
  final String? subtitle;
  final ValueChanged<bool?>? onChanged;

  const AppCheckbox({
    super.key,
    required this.value,
    required this.label,
    this.subtitle,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return CheckboxListTile(
      value: value,
      onChanged: onChanged,
      activeColor: colors.primary,
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      title: Text(
        label,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: colors.textPrimary,
        ),
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: TextStyle(fontSize: 13, color: colors.textSecondary),
            ),
    );
  }
}
