class NavigationItemAdmin {
  final String id;
  final String? parentId;
  final String code;
  final String name;
  final String itemType;
  final String? route;
  final String icon;
  final String? permissionId;
  final String? permissionCode;
  final int sortOrder;
  final bool isActive;
  final String createdAt;
  final String updatedAt;

  const NavigationItemAdmin({
    required this.id,
    this.parentId,
    required this.code,
    required this.name,
    required this.itemType,
    this.route,
    required this.icon,
    this.permissionId,
    this.permissionCode,
    required this.sortOrder,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  factory NavigationItemAdmin.fromJson(Map<String, dynamic> json) {
    return NavigationItemAdmin(
      id: (json['id'] ?? '').toString(),
      parentId: _nullableString(json['parent_id']),
      code: (json['code'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      itemType: (json['item_type'] ?? '').toString(),
      route: _nullableString(json['route']),
      icon: (json['icon'] ?? '').toString(),
      permissionId: _nullableString(json['permission_id']),
      permissionCode: _nullableString(json['permission_code']),
      sortOrder: (json['sort_order'] is num)
          ? (json['sort_order'] as num).toInt()
          : 0,
      isActive: json['is_active'] == true,
      createdAt: (json['created_at'] ?? '').toString(),
      updatedAt: (json['updated_at'] ?? '').toString(),
    );
  }

  static String? _nullableString(Object? value) {
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }
}

class NavigationItemCreatePayload {
  final String? parentId;
  final String code;
  final String name;
  final String itemType;
  final String? route;
  final String icon;
  final String? permissionId;
  final int sortOrder;
  final bool isActive;

  const NavigationItemCreatePayload({
    this.parentId,
    required this.code,
    required this.name,
    required this.itemType,
    this.route,
    required this.icon,
    this.permissionId,
    this.sortOrder = 0,
    this.isActive = true,
  });

  Map<String, dynamic> toJson() => {
    'parent_id': parentId,
    'code': code.trim().toUpperCase(),
    'name': name.trim(),
    'item_type': itemType.trim().toUpperCase(),
    'route': itemType.toUpperCase() == 'GROUP' ? null : route,
    'icon': icon.trim(),
    'permission_id': permissionId,
    'sort_order': sortOrder,
    'is_active': isActive,
  };
}

class NavigationItemUpdatePayload {
  final String? parentId;
  final String? name;
  final String? itemType;
  final String? route;
  final String? icon;
  final String? permissionId;
  final int? sortOrder;

  const NavigationItemUpdatePayload({
    this.parentId,
    this.name,
    this.itemType,
    this.route,
    this.icon,
    this.permissionId,
    this.sortOrder,
  });

  Map<String, dynamic> toJson() => {
    'parent_id': parentId,
    if (name != null) 'name': name!.trim(),
    if (itemType != null) 'item_type': itemType!.trim().toUpperCase(),
    'route': itemType?.toUpperCase() == 'GROUP' ? null : route,
    if (icon != null) 'icon': icon!.trim(),
    'permission_id': permissionId,
    if (sortOrder != null) 'sort_order': sortOrder,
  };
}

class RoleNavigationMapping {
  final String id;
  final String roleId;
  final String navigationItemId;
  final String code;
  final String name;
  final String itemType;
  final String? route;
  final String icon;
  final String? permissionCode;
  final bool showInDrawer;
  final bool showInBottomNav;
  final bool showInMore;
  final bool showInQuickActions;
  final int drawerOrder;
  final int bottomNavOrder;
  final int moreOrder;
  final int quickActionOrder;
  final bool isActive;

  const RoleNavigationMapping({
    required this.id,
    required this.roleId,
    required this.navigationItemId,
    required this.code,
    required this.name,
    required this.itemType,
    this.route,
    required this.icon,
    this.permissionCode,
    required this.showInDrawer,
    required this.showInBottomNav,
    required this.showInMore,
    required this.showInQuickActions,
    required this.drawerOrder,
    required this.bottomNavOrder,
    required this.moreOrder,
    required this.quickActionOrder,
    required this.isActive,
  });

  factory RoleNavigationMapping.fromJson(Map<String, dynamic> json) {
    return RoleNavigationMapping(
      id: (json['id'] ?? '').toString(),
      roleId: (json['role_id'] ?? '').toString(),
      navigationItemId: (json['navigation_item_id'] ?? '').toString(),
      code: (json['code'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      itemType: (json['item_type'] ?? '').toString(),
      route: json['route']?.toString(),
      icon: (json['icon'] ?? '').toString(),
      permissionCode: json['permission_code']?.toString(),
      showInDrawer: json['show_in_drawer'] == true,
      showInBottomNav: json['show_in_bottom_nav'] == true,
      showInMore: json['show_in_more'] == true,
      showInQuickActions: json['show_in_quick_actions'] == true,
      drawerOrder: (json['drawer_order'] is num)
          ? (json['drawer_order'] as num).toInt()
          : 0,
      bottomNavOrder: (json['bottom_nav_order'] is num)
          ? (json['bottom_nav_order'] as num).toInt()
          : 0,
      moreOrder: (json['more_order'] is num)
          ? (json['more_order'] as num).toInt()
          : 0,
      quickActionOrder: (json['quick_action_order'] is num)
          ? (json['quick_action_order'] as num).toInt()
          : 0,
      isActive: json['is_active'] == true,
    );
  }
}

class RoleNavigationEntryInput {
  final String navigationItemId;
  final bool showInDrawer;
  final bool showInBottomNav;
  final bool showInMore;
  final bool showInQuickActions;
  final int drawerOrder;
  final int bottomNavOrder;
  final int moreOrder;
  final int quickActionOrder;
  final bool isActive;

  const RoleNavigationEntryInput({
    required this.navigationItemId,
    this.showInDrawer = false,
    this.showInBottomNav = false,
    this.showInMore = false,
    this.showInQuickActions = false,
    this.drawerOrder = 0,
    this.bottomNavOrder = 0,
    this.moreOrder = 0,
    this.quickActionOrder = 0,
    this.isActive = true,
  });

  factory RoleNavigationEntryInput.fromMapping(RoleNavigationMapping mapping) {
    return RoleNavigationEntryInput(
      navigationItemId: mapping.navigationItemId,
      showInDrawer: mapping.showInDrawer,
      showInBottomNav: mapping.showInBottomNav,
      showInMore: mapping.showInMore,
      showInQuickActions: mapping.showInQuickActions,
      drawerOrder: mapping.drawerOrder,
      bottomNavOrder: mapping.bottomNavOrder,
      moreOrder: mapping.moreOrder,
      quickActionOrder: mapping.quickActionOrder,
      isActive: mapping.isActive,
    );
  }

  RoleNavigationEntryInput copyWith({
    bool? showInDrawer,
    bool? showInBottomNav,
    bool? showInMore,
    bool? showInQuickActions,
    int? drawerOrder,
    int? bottomNavOrder,
    int? moreOrder,
    int? quickActionOrder,
    bool? isActive,
  }) {
    return RoleNavigationEntryInput(
      navigationItemId: navigationItemId,
      showInDrawer: showInDrawer ?? this.showInDrawer,
      showInBottomNav: showInBottomNav ?? this.showInBottomNav,
      showInMore: showInMore ?? this.showInMore,
      showInQuickActions: showInQuickActions ?? this.showInQuickActions,
      drawerOrder: drawerOrder ?? this.drawerOrder,
      bottomNavOrder: bottomNavOrder ?? this.bottomNavOrder,
      moreOrder: moreOrder ?? this.moreOrder,
      quickActionOrder: quickActionOrder ?? this.quickActionOrder,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toJson() => {
    'navigation_item_id': navigationItemId,
    'show_in_drawer': showInDrawer,
    'show_in_bottom_nav': showInBottomNav,
    'show_in_more': showInMore,
    'show_in_quick_actions': showInQuickActions,
    'drawer_order': drawerOrder,
    'bottom_nav_order': bottomNavOrder,
    'more_order': moreOrder,
    'quick_action_order': quickActionOrder,
    'is_active': isActive,
  };
}

class RoleNavigationData {
  final Map<String, dynamic> roleJson;
  final List<RoleNavigationMapping> items;

  const RoleNavigationData({required this.roleJson, required this.items});

  factory RoleNavigationData.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = rawItems is List
        ? rawItems
              .whereType<Map>()
              .map(
                (entry) => RoleNavigationMapping.fromJson(
                  Map<String, dynamic>.from(entry),
                ),
              )
              .toList()
        : const <RoleNavigationMapping>[];

    return RoleNavigationData(
      roleJson: json['role'] is Map
          ? Map<String, dynamic>.from(json['role'] as Map)
          : const {},
      items: List.unmodifiable(items),
    );
  }
}
