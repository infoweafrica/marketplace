class ServerException implements Exception {
  final String message;
  final int? statusCode;
  const ServerException({this.message = 'Server error', this.statusCode});

  String get userMessage => 'Something went wrong on our end. Please try again in a moment.';

  @override
  String toString() =>
      'ServerException: $message${statusCode != null ? ' (status: $statusCode)' : ''}';
}

class CacheException implements Exception {
  String get userMessage => 'Something went wrong loading saved data.';
}

class NetworkException implements Exception {
  final String message;
  final int? statusCode;
  const NetworkException({this.message = 'Network error', this.statusCode});

  String get userMessage => 'No internet connection. Please check your network and try again.';

  @override
  String toString() =>
      'NetworkException: $message${statusCode != null ? ' (status: $statusCode)' : ''}';
}

class AuthException implements Exception {
  final String message;
  final String? code;
  const AuthException({required this.message, this.code});

  String get userMessage => 'We couldn\'t sign you in. Please try again.';

  @override
  String toString() => 'AuthException: $message${code != null ? ' (code: $code)' : ''}';
}

class NotFoundException implements Exception {
  final String message;
  final int? statusCode;
  const NotFoundException({this.message = 'Not found', this.statusCode});

  String get userMessage => 'We couldn\'t find what you were looking for.';

  @override
  String toString() =>
      'NotFoundException: $message${statusCode != null ? ' (status: $statusCode)' : ''}';
}

class PaymentException implements Exception {
  final String message;
  final String? code;
  const PaymentException({required this.message, this.code});

  String get userMessage => message;

  @override
  String toString() => 'PaymentException: $message${code != null ? ' (code: $code)' : ''}';
}

class AppException implements Exception {
  final String message;
  final int? statusCode;
  final String? code;
  const AppException({
    this.message = 'Application error',
    this.statusCode,
    this.code,
  });

  String get userMessage => 'Something went wrong. Please try again.';

  @override
  String toString() =>
      'AppException: $message${statusCode != null ? ' (status: $statusCode)' : ''}';
}

class ValidationException implements Exception {
  final String message;
  final int? statusCode;
  final Map<String, String>? fieldErrors;
  const ValidationException({
    required this.message,
    this.statusCode,
    this.fieldErrors,
  });

  String get userMessage => message;

  @override
  String toString() =>
      'ValidationException: $message${statusCode != null ? ' (status: $statusCode)' : ''}';
}

class UnauthorizedException implements Exception {
  final String message;
  final int? statusCode;
  const UnauthorizedException({required this.message, this.statusCode});

  String get userMessage => 'Your session has expired. Please sign in again.';

  @override
  String toString() =>
      'UnauthorizedException: $message${statusCode != null ? ' (status: $statusCode)' : ''}';
}

class ForbiddenException implements Exception {
  final String message;
  final int? statusCode;
  const ForbiddenException({required this.message, this.statusCode});

  String get userMessage => 'You don\'t have permission to do that.';

  @override
  String toString() =>
      'ForbiddenException: $message${statusCode != null ? ' (status: $statusCode)' : ''}';
}

class RateLimitException implements Exception {
  final String message;
  final int? statusCode;
  final Duration? retryAfter;
  const RateLimitException({
    required this.message,
    this.statusCode,
    this.retryAfter,
  });

  String get userMessage => 'You\'re doing that too much. Please wait a moment and try again.';

  @override
  String toString() =>
      'RateLimitException: $message${statusCode != null ? ' (status: $statusCode)' : ''}';
}

String userFacingMessage(Object error) {
  if (error is ServerException) return error.userMessage;
  if (error is CacheException) return error.userMessage;
  if (error is NetworkException) return error.userMessage;
  if (error is AuthException) return error.userMessage;
  if (error is NotFoundException) return error.userMessage;
  if (error is PaymentException) return error.userMessage;
  if (error is AppException) return error.userMessage;
  if (error is ValidationException) return error.userMessage;
  if (error is UnauthorizedException) return error.userMessage;
  if (error is ForbiddenException) return error.userMessage;
  if (error is RateLimitException) return error.userMessage;
  return 'Something went wrong. Please try again.';
}
