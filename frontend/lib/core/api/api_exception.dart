import 'package:dio/dio.dart';

/// One field error from the API: { field, rule, message }.
class FieldError {
  const FieldError({required this.message, this.field, this.rule});

  final String message;
  final String? field;
  final String? rule;

  factory FieldError.fromJson(Map<String, dynamic> json) => FieldError(
        message: json['message'] as String? ?? '',
        field: json['field'] as String?,
        rule: json['rule'] as String?,
      );
}

/// Every failed request ends up as an [ApiException] with the API's
/// standard shape: { "message": "...", "errors": [...] }.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.errors = const []});

  final String message;
  final int? statusCode;
  final List<FieldError> errors;

  bool get isNetworkError => statusCode == null;
  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;
  bool get isConflict => statusCode == 409;
  bool get isValidation => statusCode == 422;

  factory ApiException.fromDio(DioException e) {
    final response = e.response;
    if (response == null) {
      return const ApiException(
        'No pudimos conectar con el servidor. Revisa que la API esté encendida.',
      );
    }
    final data = response.data;
    if (data is Map<String, dynamic>) {
      final rawErrors = data['errors'];
      return ApiException(
        data['message'] as String? ?? 'Ocurrió un error inesperado',
        statusCode: response.statusCode,
        errors: rawErrors is List
            ? rawErrors.whereType<Map<String, dynamic>>().map(FieldError.fromJson).toList()
            : const [],
      );
    }
    return ApiException('Ocurrió un error inesperado', statusCode: response.statusCode);
  }

  @override
  String toString() => 'ApiException($statusCode): $message';
}
