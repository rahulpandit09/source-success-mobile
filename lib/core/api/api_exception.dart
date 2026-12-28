import 'package:dio/dio.dart';

import 'api_response.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final Map<String, String> fieldErrors;
  final List<Map<String, String>> errors;
  final int? retryAfterSeconds;
  final bool isNetworkError;
  final bool isTimeout;
  final bool isCancelled;

  const ApiException({
    required this.message,
    this.statusCode,
    this.fieldErrors = const {},
    this.errors = const [],
    this.retryAfterSeconds,
    this.isNetworkError = false,
    this.isTimeout = false,
    this.isCancelled = false,
  });

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;
  bool get isConflict => statusCode == 409;
  bool get isValidationError => statusCode == 422;
  bool get isRateLimited => statusCode == 429;
  bool get isServerError => statusCode != null && statusCode! >= 500;

  /// Returns true when the error represents a transient connectivity issue
  /// rather than a definitive auth/validation rejection.
  bool get isRecoverableNetworkFailure => isNetworkError || isTimeout;

  String? fieldError(String field) => fieldErrors[field];

  factory ApiException.fromDioException(DioException error) {
    if (error.error is ApiException) {
      return error.error! as ApiException;
    }

    switch (error.type) {
      case DioExceptionType.cancel:
        return const ApiException(
          message: 'Request was cancelled.',
          isCancelled: true,
        );
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiException(
          message: 'Request timed out. Please check your connection and retry.',
          isNetworkError: true,
          isTimeout: true,
        );
      case DioExceptionType.connectionError:
      case DioExceptionType.badCertificate:
        return const ApiException(
          message: 'Unable to reach the server. Please check your internet connection.',
          isNetworkError: true,
        );
      case DioExceptionType.unknown:
        if (error.response == null) {
          return const ApiException(
            message: 'Network error occurred. Please check your connection and try again.',
            isNetworkError: true,
          );
        }
        return _fromResponse(error.response!);
      case DioExceptionType.badResponse:
        final response = error.response;
        if (response == null) {
          return const ApiException(
            message: 'Unexpected empty response from the server.',
          );
        }
        return _fromResponse(response);
    }
  }

  static ApiException _fromResponse(Response<dynamic> response) {
    final statusCode = response.statusCode;
    final retryAfter = _parseRetryAfter(response.headers);
    final body = response.data;

    String? message;
    final fieldErrors = <String, String>{};
    var errorList = <Map<String, String>>[];

    if (body is Map) {
      final map = Map<String, dynamic>.from(body);

      if (map['message'] is String && (map['message'] as String).isNotEmpty) {
        message = (map['message'] as String).trim();
      }

      final parsedEnvelopeErrors = ApiResponse.parseErrorList(map['errors']);
      if (parsedEnvelopeErrors != null) {
        errorList = parsedEnvelopeErrors;
        for (final entry in parsedEnvelopeErrors) {
          final field = entry['field'] ?? entry['loc'];
          final detail = entry['message'] ?? entry['msg'];
          if (field != null && field.isNotEmpty && detail != null) {
            fieldErrors[field] = detail;
          }
        }
      }

      // Non-envelope FastAPI error format (`{"detail": ...}`).
      final detail = map['detail'];
      if (detail is String && detail.trim().isNotEmpty) {
        message ??= detail.trim();
      } else if (detail is List) {
        for (final item in detail) {
          if (item is Map) {
            final locRaw = item['loc'];
            final msgRaw = item['msg']?.toString();
            String fieldName = '';
            if (locRaw is List && locRaw.isNotEmpty) {
              fieldName = locRaw
                  .where((part) => part != 'body' && part != 'query')
                  .map((part) => part.toString())
                  .join('.');
            }
            if (msgRaw != null && msgRaw.isNotEmpty) {
              if (fieldName.isNotEmpty) {
                fieldErrors[fieldName] = msgRaw;
                errorList.add({'field': fieldName, 'message': msgRaw});
              } else {
                errorList.add({'message': msgRaw});
              }
            }
          }
        }
      }
    }

    if (message == null || message.isEmpty) {
      if (fieldErrors.isNotEmpty) {
        message = fieldErrors.values.first;
      } else {
        message = _defaultMessageForStatus(statusCode, retryAfter);
      }
    }

    return ApiException(
      message: message,
      statusCode: statusCode,
      fieldErrors: fieldErrors,
      errors: errorList,
      retryAfterSeconds: retryAfter,
    );
  }

  static int? _parseRetryAfter(Headers headers) {
    final raw = headers.value('retry-after');
    if (raw == null || raw.trim().isEmpty) return null;
    return int.tryParse(raw.trim());
  }

  static String _defaultMessageForStatus(int? statusCode, int? retryAfter) {
    return switch (statusCode) {
      400 => 'The request could not be processed. Please review your input.',
      401 => 'Your session has expired. Please sign in again.',
      403 => 'You do not have permission to perform this action.',
      404 => 'The requested resource was not found.',
      409 => 'This record conflicts with an existing entry.',
      422 => 'Please correct the highlighted validation errors.',
      429 =>
        retryAfter != null
            ? 'Too many attempts. Please try again in $retryAfter seconds.'
            : 'Too many attempts. Please wait a moment and try again.',
      final code when code != null && code >= 500 =>
        'Server error occurred. Please try again shortly.',
      _ => 'Something went wrong. Please try again.',
    };
  }

  @override
  String toString() => message;
}
