import 'package:equatable/equatable.dart';

/// Base failure class used in the domain layer
abstract class Failure extends Equatable {
  final String message;
  final int? statusCode;

  const Failure({required this.message, this.statusCode});

  @override
  List<Object?> get props => [message, statusCode];
}

/// Server-related failures
class ServerFailure extends Failure {
  const ServerFailure({required super.message, super.statusCode});
}

/// Network / connectivity failures
class NetworkFailure extends Failure {
  const NetworkFailure({required super.message, super.statusCode});
}

/// Cache / local storage failures
class CacheFailure extends Failure {
  const CacheFailure({required super.message, super.statusCode});
}

/// Authentication failures
class AuthFailure extends Failure {
  final String? code;

  const AuthFailure({required super.message, super.statusCode, this.code});

  @override
  List<Object?> get props => [...super.props, code];
}

/// Payment failures
class PaymentFailure extends Failure {
  final String? transactionId;

  const PaymentFailure({
    required super.message,
    super.statusCode,
    this.transactionId,
  });

  @override
  List<Object?> get props => [...super.props, transactionId];
}

/// Validation failures
class ValidationFailure extends Failure {
  final Map<String, String>? fieldErrors;

  const ValidationFailure({
    required super.message,
    super.statusCode,
    this.fieldErrors,
  });

  @override
  List<Object?> get props => [...super.props, fieldErrors];
}

/// Not found failures
class NotFoundFailure extends Failure {
  const NotFoundFailure({required super.message, super.statusCode});
}

/// Unauthorized failures
class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure({required super.message, super.statusCode});
}

/// Forbidden failures
class ForbiddenFailure extends Failure {
  const ForbiddenFailure({required super.message, super.statusCode});
}

/// Rate limit failures
class RateLimitFailure extends Failure {
  final Duration? retryAfter;

  const RateLimitFailure({
    required super.message,
    super.statusCode,
    this.retryAfter,
  });

  @override
  List<Object?> get props => [...super.props, retryAfter];
}
