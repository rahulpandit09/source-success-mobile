import 'package:material_ui/material_ui.dart';

enum NavigationItemKind {
  group('GROUP'),
  page('PAGE'),
  action('ACTION'),
  unknown('UNKNOWN');

  final String raw;
  const NavigationItemKind(this.raw);

  static NavigationItemKind fromString(String? value) {
    final normalized = value?.trim().toUpperCase();
    return switch (normalized) {
      'GROUP' => NavigationItemKind.group,
      'PAGE' => NavigationItemKind.page,
      'ACTION' => NavigationItemKind.action,
      _ => NavigationItemKind.unknown,
    };
  }
}

class ResolvedNavigationItem {
  final String id;
  final String code;
  final String name;
  final String itemType;
  final NavigationItemKind kind;
  final String? route;
  final String icon;
  final String? permissionCode;
  final int sortOrder;
  final List<ResolvedNavigationItem> children;

  const ResolvedNavigationItem({
    required this.id,
    required this.code,
    required this.name,
    required this.itemType,
    required this.kind,
    this.route,
    required this.icon,
    this.permissionCode,
    required this.sortOrder,
    this.children = const [],
  });

  factory ResolvedNavigationItem.fromJson(Map<String, dynamic> json) {
    final rawType = (json['item_type'] ?? '').toString();
    final rawChildren = json['children'];
    final children = <ResolvedNavigationItem>[];
    if (rawChildren is List) {
      for (final child in rawChildren) {
        if (child is Map) {
          children.add(
            ResolvedNavigationItem.fromJson(Map<String, dynamic>.from(child)),
          );
        }
      }
      children.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    }

    return ResolvedNavigationItem(
      id: (json['id'] ?? '').toString(),
      code: (json['code'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      itemType: rawType,
      kind: NavigationItemKind.fromString(rawType),
      route: _nullableString(json['route']),
      icon: (json['icon'] ?? '').toString(),
      permissionCode: _nullableString(json['permission_code']),
      sortOrder: (json['sort_order'] is num)
          ? (json['sort_order'] as num).toInt()
          : 0,
      children: List.unmodifiable(children),
    );
  }

  static String? _nullableString(Object? value) {
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }
}

class ResolvedNavigation {
  final List<ResolvedNavigationItem> drawer;
  final List<ResolvedNavigationItem> bottomNavigation;
  final List<ResolvedNavigationItem> moreMenu;
  final List<ResolvedNavigationItem> quickActions;

  const ResolvedNavigation({
    this.drawer = const [],
    this.bottomNavigation = const [],
    this.moreMenu = const [],
    this.quickActions = const [],
  });

  const ResolvedNavigation.empty()
    : drawer = const [],
      bottomNavigation = const [],
      moreMenu = const [],
      quickActions = const [];

  factory ResolvedNavigation.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const ResolvedNavigation.empty();
    return ResolvedNavigation(
      drawer: _parseList(json['drawer']),
      bottomNavigation: _parseList(json['bottom_navigation']),
      moreMenu: _parseList(json['more_menu']),
      quickActions: _parseList(json['quick_actions']),
    );
  }

  static List<ResolvedNavigationItem> _parseList(Object? raw) {
    if (raw is! List) return const [];
    final items = <ResolvedNavigationItem>[];
    for (final entry in raw) {
      if (entry is Map) {
        items.add(
          ResolvedNavigationItem.fromJson(Map<String, dynamic>.from(entry)),
        );
      }
    }
    items.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return List.unmodifiable(items);
  }
}

class NavigationIconRegistry {
  NavigationIconRegistry._();

  static const Map<String, IconData> _icons = {
    'home': Icons.home_outlined,
    'dashboard': Icons.dashboard_outlined,
    'book': Icons.menu_book_outlined,
    'book-open': Icons.auto_stories_outlined,
    'check-square': Icons.fact_check_outlined,
    'file-text': Icons.description_outlined,
    'award': Icons.emoji_events_outlined,
    'folder': Icons.folder_outlined,
    'file': Icons.insert_drive_file_outlined,
    'video': Icons.video_library_outlined,
    'download': Icons.download_outlined,
    'user': Icons.person_outline,
    'users': Icons.people_outline,
    'shield': Icons.admin_panel_settings_outlined,
    'lock': Icons.lock_outline,
    'key': Icons.key_outlined,
    'menu': Icons.menu_outlined,
    'compass': Icons.explore_outlined,
    'layers': Icons.layers_outlined,
    'settings': Icons.settings_outlined,
    'grid': Icons.grid_view_outlined,
    'edit': Icons.edit_outlined,
    'play-circle': Icons.play_circle_outline,
    'check-circle': Icons.check_circle_outline,
    'calendar': Icons.calendar_today_outlined,
    'bar-chart': Icons.bar_chart_outlined,
    'clipboard': Icons.assignment_outlined,
  };

  static List<String> get knownIconKeys => _icons.keys.toList()..sort();

  static IconData resolve(String? key) {
    if (key == null) return Icons.apps_outlined;
    final normalized = key.trim().toLowerCase().replaceAll('_', '-');
    return _icons[normalized] ?? Icons.apps_outlined;
  }
}
