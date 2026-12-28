class ApiResponse<T> {
  final bool success;
  final String message;
  final T? data;
  final List<Map<String, String>>? errors;

  const ApiResponse({
    required this.success,
    required this.message,
    this.data,
    this.errors,
  });

  factory ApiResponse.fromJson(
    Map<String, dynamic> json, {
    T Function(Object? raw)? fromData,
  }) {
    final rawData = json['data'];
    final parsedData = (rawData == null || fromData == null)
        ? null
        : fromData(rawData);

    return ApiResponse<T>(
      success: json['success'] == true,
      message: (json['message'] ?? '').toString(),
      data: parsedData,
      errors: parseErrorList(json['errors']),
    );
  }

  /// Parses the backend's nullable `errors` array safely.
  static List<Map<String, String>>? parseErrorList(Object? rawErrors) {
    if (rawErrors == null) return null;
    if (rawErrors is! List) return null;

    final result = <Map<String, String>>[];
    for (final entry in rawErrors) {
      if (entry is Map) {
        final mapped = <String, String>{};
        entry.forEach((key, value) {
          mapped[key.toString()] = value?.toString() ?? '';
        });
        if (mapped.isNotEmpty) {
          result.add(mapped);
        }
      } else if (entry != null) {
        result.add({'message': entry.toString()});
      }
    }
    return result;
  }

  /// Returns the parsed `data` or throws a [StateError] when absent.
  T requireData() {
    final value = data;
    if (value == null) {
      throw StateError(
        message.isNotEmpty
            ? message
            : 'Expected response data was missing from the server.',
      );
    }
    return value;
  }
}
