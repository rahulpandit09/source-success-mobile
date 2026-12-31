import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/appearance_preferences.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../../../shared/widgets/app_status_badge.dart';
import '../../../shared/widgets/app_text_field.dart';

class AppearanceSettingsScreen extends ConsumerStatefulWidget {
  const AppearanceSettingsScreen({super.key});

  @override
  ConsumerState<AppearanceSettingsScreen> createState() =>
      _AppearanceSettingsScreenState();
}

class _AppearanceSettingsScreenState
    extends ConsumerState<AppearanceSettingsScreen> {
  final TextEditingController _previewFieldController = TextEditingController(
    text: 'Mathematics Batch A — 2026',
  );

  @override
  void dispose() {
    _previewFieldController.dispose();
    super.dispose();
  }

  Future<void> _confirmReset(ThemeController controller) async {
    final confirmed = await AppDialog.confirm(
      context,
      title: 'Reset Appearance Settings',
      message: 'Restore Appearance Mode (System Sync), Sapphire Blue palette, and Sans-Serif Normal font?',
      confirmText: 'Reset',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    await controller.resetToDefaults();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(content: Text('Appearance settings reset to defaults.')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(themeControllerProvider);
    final controller = ref.read(themeControllerProvider.notifier);
    final colors = context.appColors;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        _buildHeaderCard(context, prefs, controller, colors),
        const SizedBox(height: 18),
        _SectionHeader(
          icon: Icons.contrast_outlined,
          title: 'Appearance Mode',
          subtitle: 'Choose Light, Dark, or follow your Android system theme.',
        ),
        const SizedBox(height: 10),
        _buildAppearanceModeGrid(prefs, controller),
        const SizedBox(height: 22),
        _SectionHeader(
          icon: Icons.palette_outlined,
          title: 'Corporate Color Palette',
          subtitle: 'Applies across buttons, bars, navigation, and highlights.',
        ),
        const SizedBox(height: 10),
        _buildPaletteGrid(prefs, controller),
        const SizedBox(height: 22),
        _SectionHeader(
          icon: Icons.text_fields_outlined,
          title: 'Corporate Font Style',
          subtitle: 'Bundled offline typography applied globally with readable input fallbacks.',
        ),
        const SizedBox(height: 10),
        _buildFontStyleGrid(prefs, controller),
        const SizedBox(height: 22),
        _SectionHeader(
          icon: Icons.preview_outlined,
          title: 'Live Preview',
          subtitle: 'Updates immediately as you change any appearance option.',
        ),
        const SizedBox(height: 10),
        _buildLivePreview(context, prefs, colors),
      ],
    );
  }

  Widget _buildHeaderCard(
    BuildContext context,
    AppearancePreferences prefs,
    ThemeController controller,
    AppThemeColors colors,
  ) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.infoBackground,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.tune_outlined, color: colors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Appearance & Theme',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Changes save automatically across app restarts.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppStatusBadge(label: _themeModeLabel(prefs.themeMode)),
              AppStatusBadge(
                label: prefs.palette.label,
                tone: StatusBadgeTone.neutral,
              ),
              AppStatusBadge(
                label: prefs.fontStyle.label,
                tone: StatusBadgeTone.neutral,
              ),
              TextButton.icon(
                onPressed: prefs.isDefault
                    ? null
                    : () => _confirmReset(controller),
                icon: const Icon(Icons.restart_alt, size: 18),
                label: const Text('Reset to Defaults'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAppearanceModeGrid(
    AppearancePreferences prefs,
    ThemeController controller,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1.0);
        final useVertical = constraints.maxWidth < 360 || textScale > 1.35;
        final modes = [
          (
            mode: ThemeMode.light,
            title: 'Light Mode',
            subtitle: 'Bright surfaces',
            icon: Icons.light_mode_outlined,
          ),
          (
            mode: ThemeMode.dark,
            title: 'Dark Mode',
            subtitle: 'Low-glare dark',
            icon: Icons.dark_mode_outlined,
          ),
          (
            mode: ThemeMode.system,
            title: 'System Sync',
            subtitle: 'Match Android',
            icon: Icons.brightness_auto_outlined,
          ),
        ];

        if (useVertical) {
          return Column(
            children: [
              for (var i = 0; i < modes.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                _AppearanceModeCard(
                  mode: modes[i].mode,
                  title: modes[i].title,
                  subtitle: modes[i].subtitle,
                  icon: modes[i].icon,
                  selected: prefs.themeMode == modes[i].mode,
                  onTap: () => controller.setThemeMode(modes[i].mode),
                ),
              ],
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < modes.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(
                child: _AppearanceModeCard(
                  mode: modes[i].mode,
                  title: modes[i].title,
                  subtitle: modes[i].subtitle,
                  icon: modes[i].icon,
                  selected: prefs.themeMode == modes[i].mode,
                  onTap: () => controller.setThemeMode(modes[i].mode),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildPaletteGrid(
    AppearancePreferences prefs,
    ThemeController controller,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1.0);
        final columns = (constraints.maxWidth >= 360 && textScale <= 1.35)
            ? 2
            : 1;
        final spacing = 10.0;
        final cardWidth = columns == 1
            ? constraints.maxWidth
            : (constraints.maxWidth - spacing) / 2;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: CorporateColorPalette.values.map((palette) {
            return SizedBox(
              width: cardWidth,
              child: _ColorPaletteCard(
                palette: palette,
                selected: prefs.palette == palette,
                onTap: () => controller.setPalette(palette),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildFontStyleGrid(
    AppearancePreferences prefs,
    ThemeController controller,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1.0);
        final columns = (constraints.maxWidth >= 600 && textScale <= 1.3)
            ? 2
            : 1;
        final spacing = 10.0;
        final cardWidth = columns == 1
            ? constraints.maxWidth
            : (constraints.maxWidth - spacing) / 2;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: CorporateFontStyle.values.map((style) {
            return SizedBox(
              width: cardWidth,
              child: _FontStyleCard(
                fontStyle: style,
                selected: prefs.fontStyle == style,
                onTap: () => controller.setFontStyle(style),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildLivePreview(
    BuildContext context,
    AppearancePreferences prefs,
    AppThemeColors colors,
  ) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Academic Performance Overview',
                  style: textTheme.headlineSmall,
                ),
              ),
              const SizedBox(width: 8),
              AppStatusBadge(label: prefs.palette.label),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Stay aligned with daily class schedules, test results, and role-based workflows across light and dark modes.',
            style: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: const [
              AppStatusBadge.active(label: 'Active'),
              AppStatusBadge(
                label: 'Pending Review',
                tone: StatusBadgeTone.warning,
              ),
              AppStatusBadge(
                label: 'Action Required',
                tone: StatusBadgeTone.error,
              ),
              AppStatusBadge(label: 'Synced', tone: StatusBadgeTone.info),
            ],
          ),
          const SizedBox(height: 14),
          AppTextField(
            controller: _previewFieldController,
            labelText: 'Sample Text Field',
            hintText: 'Enter batch or course title',
            prefixIcon: Icon(Icons.edit_outlined, color: colors.primary),
          ),
          const SizedBox(height: 14),
          AppButton(text: 'PRIMARY ACTION', onPressed: () {}),
          const SizedBox(height: 10),
          AppButton(
            text: 'SECONDARY ACTION',
            isOutlined: true,
            onPressed: () {},
          ),
        ],
      ),
    );
  }

  String _themeModeLabel(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.light => 'Light Mode',
      ThemeMode.dark => 'Dark Mode',
      ThemeMode.system => 'System Sync',
    };
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: colors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: textTheme.titleMedium),
              const SizedBox(height: 2),
              Text(subtitle, style: textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

class _AppearanceModeCard extends StatelessWidget {
  final ThemeMode mode;
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _AppearanceModeCard({
    required this.mode,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final borderColor = selected ? colors.primary : colors.border;

    return Semantics(
      selected: selected,
      button: true,
      label: title,
      child: Material(
        color: selected ? colors.infoBackground : colors.surface,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderColor, width: selected ? 2 : 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildMiniPreview(colors),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      icon,
                      size: 18,
                      color: selected ? colors.primary : colors.textSecondary,
                    ),
                    const Spacer(),
                    if (selected)
                      Icon(Icons.check_circle, size: 18, color: colors.primary),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: selected ? colors.primary : colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: colors.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMiniPreview(AppThemeColors colors) {
    const lightBg = Color(0xFFF1F5F9);
    const darkBg = Color(0xFF0F172A);
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        height: 30,
        child: switch (mode) {
          ThemeMode.light => Container(
            color: lightBg,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                Container(
                  width: 14,
                  height: 6,
                  decoration: BoxDecoration(
                    color: colors.palette.primary,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ],
            ),
          ),
          ThemeMode.dark => Container(
            color: darkBg,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                Container(
                  width: 14,
                  height: 6,
                  decoration: BoxDecoration(
                    color: colors.palette.lightAccent,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: const Color(0xFF334155),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ],
            ),
          ),
          ThemeMode.system => Row(
            children: [
              Expanded(
                child: Container(
                  color: lightBg,
                  alignment: Alignment.center,
                  child: Container(
                    width: 14,
                    height: 6,
                    decoration: BoxDecoration(
                      color: colors.palette.primary,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Container(
                  color: darkBg,
                  alignment: Alignment.center,
                  child: Container(
                    width: 14,
                    height: 6,
                    decoration: BoxDecoration(
                      color: colors.palette.lightAccent,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
            ],
          ),
        },
      ),
    );
  }
}

class _ColorPaletteCard extends StatelessWidget {
  final CorporateColorPalette palette;
  final bool selected;
  final VoidCallback onTap;

  const _ColorPaletteCard({
    required this.palette,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final borderColor = selected ? palette.primary : colors.border;

    return Semantics(
      selected: selected,
      button: true,
      label: palette.label,
      child: Material(
        color: selected ? colors.infoBackground : colors.surface,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderColor, width: selected ? 2 : 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _SwatchDot(color: palette.primary, size: 22),
                    const SizedBox(width: 6),
                    _SwatchDot(color: palette.darkAccent, size: 18),
                    const SizedBox(width: 6),
                    _SwatchDot(color: palette.lightAccent, size: 18),
                    const Spacer(),
                    if (selected)
                      Icon(Icons.check_circle, size: 20, color: colors.primary)
                    else if (palette.isDefault)
                      const AppStatusBadge(
                        label: 'Default',
                        tone: StatusBadgeTone.neutral,
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  palette.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: selected ? colors.primary : colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  palette.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: colors.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SwatchDot extends StatelessWidget {
  final Color color;
  final double size;

  const _SwatchDot({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.7),
          width: 1.5,
        ),
      ),
    );
  }
}

class _FontStyleCard extends StatelessWidget {
  final CorporateFontStyle fontStyle;
  final bool selected;
  final VoidCallback onTap;

  const _FontStyleCard({
    required this.fontStyle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final previewStyle = TextStyle(
      fontFamily: fontStyle.fontFamily,
      fontStyle: fontStyle.defaultFontStyle,
      fontFamilyFallback: const ['Inter'],
    );

    return Semantics(
      selected: selected,
      button: true,
      label: '${fontStyle.label} ${fontStyle.familyDisplayName}',
      child: Material(
        color: selected ? colors.infoBackground : colors.surface,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected ? colors.primary : colors.border,
                width: selected ? 2 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected ? colors.primary : colors.surfaceMuted,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Aa',
                        style: previewStyle.copyWith(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: selected ? colors.onPrimary : colors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fontStyle.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? colors.primary
                                  : colors.textPrimary,
                            ),
                          ),
                          Text(
                            fontStyle.familyDisplayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (selected)
                      const AppStatusBadge(
                        label: 'Active',
                        tone: StatusBadgeTone.info,
                      )
                    else
                      Icon(
                        Icons.radio_button_unchecked,
                        size: 20,
                        color: colors.border,
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  fontStyle.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: colors.textSecondary),
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceMuted,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'The quick brown fox jumps',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: previewStyle.copyWith(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '0123456789',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: previewStyle.copyWith(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
