import 'package:dio/dio.dart';
import '../constants/api_constants.dart';
import '../errors/exceptions.dart';

/// Dio HTTP client with retry logic, interceptors, and offline queue support
class DioClient {
  late final Dio _dio;

  DioClient({String? baseUrl, String? authToken, int maxRetries = 3}) {
    _dio = Dio(
      BaseOptions(
        baseUrl: baseUrl ?? ApiConstants.baseUrl,
        connectTimeout: ApiConstants.connectionTimeout,
        receiveTimeout: ApiConstants.receiveTimeout,
        sendTimeout: ApiConstants.sendTimeout,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          if (authToken != null) 'Authorization': 'Bearer $authToken',
        },
        validateStatus: (status) {
          return status != null && status < 500;
        },
      ),
    );

    _dio.interceptors.addAll([
      _RetryInterceptor(maxRetries: maxRetries),
      _ErrorInterceptor(),
      LogInterceptor(
        requestBody: true,
        responseBody: true,
        error: true,
        logPrint: (obj) => print('[DIO] $obj'),
      ),
    ]);
  }

  /// Update auth token
  void updateAuthToken(String token) {
    _dio.options.headers['Authorization'] = 'Bearer $token';
  }

  /// Clear auth token
  void clearAuthToken() {
    _dio.options.headers.remove('Authorization');
  }

  /// GET request
  Future<Response> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      return await _dio.get(
        path,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onReceiveProgress: onReceiveProgress,
      );
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  /// POST request
  Future<Response> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      return await _dio.post(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  /// PUT request
  Future<Response> put(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      return await _dio.put(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  /// DELETE request
  Future<Response> delete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.delete(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  /// Upload file with progress
  Future<Response> upload(
    String path, {
    required String filePath,
    String? fileName,
    Map<String, dynamic>? extraData,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
  }) async {
    try {
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(filePath, filename: fileName),
        if (extraData != null) ...extraData,
      });

      return await _dio.post(
        path,
        data: formData,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
      );
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  Exception _handleDioException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return NetworkException(
          message: 'Connection timed out. Please check your internet.',
          statusCode: e.response?.statusCode,
        );

      case DioExceptionType.connectionError:
        return NetworkException(
          message: 'No internet connection. Please check your network.',
          statusCode: e.response?.statusCode,
        );

      case DioExceptionType.badResponse:
        final statusCode = e.response?.statusCode ?? 500;
        final data = e.response?.data;
        final message = data is Map
            ? (data['message'] ?? data['error'] ?? 'Server error')
            : 'Server error';

        switch (statusCode) {
          case 400:
            return ValidationException(
              message: message.toString(),
              statusCode: statusCode,
              fieldErrors: data is Map
                  ? Map<String, String>.from(data['errors'] ?? {})
                  : null,
            );
          case 401:
            return UnauthorizedException(
              message: message.toString(),
              statusCode: statusCode,
            );
          case 403:
            return ForbiddenException(
              message: message.toString(),
              statusCode: statusCode,
            );
          case 404:
            return NotFoundException(
              message: message.toString(),
              statusCode: statusCode,
            );
          case 429:
            return RateLimitException(
              message: message.toString(),
              statusCode: statusCode,
              retryAfter: e.response?.headers.value('retry-after') != null
                  ? Duration(
                      seconds:
                          int.tryParse(
                            e.response!.headers.value('retry-after')!,
                          ) ??
                          60,
                    )
                  : null,
            );
          default:
            return ServerException(
              message: message.toString(),
              statusCode: statusCode,
            );
        }

      case DioExceptionType.cancel:
        return AppException(message: 'Request was cancelled');

      default:
        return AppException(
          message: e.message ?? 'An unexpected error occurred',
          statusCode: e.response?.statusCode,
        );
    }
  }
}

/// Retry interceptor for failed requests
class _RetryInterceptor extends Interceptor {
  final int maxRetries;

  _RetryInterceptor({this.maxRetries = 3});

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (_shouldRetry(err) && err.requestOptions.extra['retryCount'] == null) {
      int retryCount = 0;
      while (retryCount < maxRetries) {
        retryCount++;
        await Future.delayed(Duration(milliseconds: 500 * retryCount));

        try {
          final options = err.requestOptions;
          options.extra['retryCount'] = retryCount;
          final response = await Dio().fetch(options);
          return handler.resolve(response);
        } catch (e) {
          if (retryCount >= maxRetries) {
            return handler.next(err);
          }
        }
      }
    }
    return handler.next(err);
  }

  bool _shouldRetry(DioException err) {
    return err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.sendTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.connectionError ||
        (err.response?.statusCode != null && err.response!.statusCode! >= 500);
  }
}

/// Error interceptor for consistent error handling
class _ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    handler.next(err);
  }
}
