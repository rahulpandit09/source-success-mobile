class StateOption {
  final String code;
  final String name;
  final String type;

  const StateOption({
    required this.code,
    required this.name,
    required this.type,
  });

  factory StateOption.fromJson(Map<String, dynamic> json) {
    return StateOption(
      code: (json['code'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      type: (json['type'] ?? '').toString(),
    );
  }
}

class DistrictListData {
  final StateOption state;
  final List<String> districts;

  const DistrictListData({required this.state, required this.districts});

  factory DistrictListData.fromJson(Map<String, dynamic> json) {
    final rawDistricts = json['districts'];
    final districts = rawDistricts is List
        ? rawDistricts.map((item) => item.toString()).toList()
        : const <String>[];
    return DistrictListData(
      state: StateOption.fromJson(
        Map<String, dynamic>.from(json['state'] as Map),
      ),
      districts: List.unmodifiable(districts),
    );
  }
}
