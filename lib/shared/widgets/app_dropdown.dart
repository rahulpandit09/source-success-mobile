import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

class AppDropdown extends StatelessWidget {
  final String hintText;
  final String? value;
  final List<String> items;
  final IconData? icon;
  final bool enabled;
  final ValueChanged<String?> onChanged;
  final String? Function(String?)? validator;

  const AppDropdown({
    super.key,
    required this.hintText,
    required this.value,
    required this.items,
    required this.onChanged,
    this.icon,
    this.enabled = true,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final itemStyle = AppTheme.inputTextStyle(
      context,
      fontSize: 16,
      color: colors.textPrimary,
    );
    return DropdownButtonFormField<String>(
      key: ValueKey(value),
      initialValue: value,
      isExpanded: true,
      validator: validator,
      onChanged: enabled ? onChanged : null,
      dropdownColor: colors.surface,
      icon: Icon(Icons.arrow_drop_down, color: colors.primary),
      borderRadius: BorderRadius.circular(16),
      decoration: InputDecoration(
        hintText: hintText,
        prefixIcon: icon == null ? null : Icon(icon, color: colors.primary),
      ),
      hint: Text(
        hintText,
        style: itemStyle.copyWith(color: colors.textSecondary),
      ),
      items: items.map((item) {
        return DropdownMenuItem<String>(
          value: item,
          child: Text(item, overflow: TextOverflow.ellipsis, style: itemStyle),
        );
      }).toList(),
    );
  }
}
