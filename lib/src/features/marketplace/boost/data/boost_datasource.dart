import 'package:dio/dio.dart';
import 'package:weafrica_marketplace/src/core/constants/secrets.dart';
import 'package:weafrica_marketplace/src/core/errors/exceptions.dart';
import '../domain/entities/boost.dart';

/// Supabase REST data source for boosts
class BoostDataSource {
  final Dio _dio;
  final String _supabaseUrl;
  final String _anonKey;

  BoostDataSource({required Dio dio, String? supabaseUrl, String? anonKey})
    : _dio = dio,
      _supabaseUrl = supabaseUrl ?? Secrets.supabaseUrl,
      _anonKey = anonKey ?? Secrets.supabaseAnonKey;

  Options get _headers => Options(
    headers: {
      'apikey': _anonKey,
      'Authorization': 'Bearer $_anonKey',
      'Content-Type': 'application/json',
      'Prefer': 'return=representation',
    },
  );

  String get _table => 'boosts';
  String get _url => '$_supabaseUrl/rest/v1/$_table';

  /// Create a new boost record
  Future<Boost> createBoost(Boost boost) async {
    try {
      final data = Map<String, dynamic>.from(boost.toJson())
        ..remove('id'); // let DB generate ID

      final response = await _dio.post(_url, data: data, options: _headers);

      final list = response.data as List<dynamic>;
      return Boost.fromJson(list.first as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ServerException(
        message:
            e.response?.data?['message'] ??
            e.message ??
            'Failed to create boost',
        statusCode: e.response?.statusCode,
      );
    }
  }

  /// Activate a boost after payment confirmation
  Future<void> activateBoost(String boostId) async {
    try {
      await _dio.patch(
        _url,
        queryParameters: {'id': 'eq.$boostId'},
        data: {
          'is_active': true,
          'payment_status': 'paid',
          'start_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        },
        options: _headers,
      );
    } on DioException catch (e) {
      throw ServerException(
        message:
            e.response?.data?['message'] ??
            e.message ??
            'Failed to activate boost',
        statusCode: e.response?.statusCode,
      );
    }
  }

  /// Record an impression on a boost
  Future<void> recordImpression(String boostId) async {
    try {
      await _dio.patch(
        _url,
        queryParameters: {'id': 'eq.$boostId'},
        data: {'impressions': null}, // triggers increment on server if needed
        options: Options(
          headers: {
            'apikey': _anonKey,
            'Authorization': 'Bearer $_anonKey',
            'Content-Type': 'application/json',
            'Prefer': 'return=minimal',
          },
        ),
      );
    } on DioException catch (_) {
      // Non-critical, ignore errors
    }
  }

  /// Get active boosts for a specific target
  Future<Boost?> getActiveBoostForTarget({
    required BoostTargetType targetType,
    required String targetId,
  }) async {
    try {
      final now = DateTime.now().toUtc().toIso8601String();
      final response = await _dio.get(
        _url,
        queryParameters: {
          'target_type': 'eq.${targetType.name}',
          'target_id': 'eq.$targetId',
          'is_active': 'eq.true',
          'end_at': 'gt.$now',
          'limit': '1',
          'order': 'end_at.desc',
        },
        options: _headers,
      );

      final list = response.data as List<dynamic>;
      if (list.isEmpty) return null;
      return Boost.fromJson(list.first as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ServerException(
        message:
            e.response?.data?['message'] ??
            e.message ??
            'Failed to fetch boost',
        statusCode: e.response?.statusCode,
      );
    }
  }

  /// Get all active boosts
  Future<List<Boost>> getActiveBoosts({int limit = 50, int offset = 0}) async {
    try {
      final now = DateTime.now().toUtc().toIso8601String();
      final response = await _dio.get(
        _url,
        queryParameters: {
          'is_active': 'eq.true',
          'end_at': 'gt.$now',
          'limit': limit.toString(),
          'offset': offset.toString(),
          'order': 'created_at.desc',
        },
        options: _headers,
      );

      final list = response.data as List<dynamic>;
      return list
          .cast<Map<String, dynamic>>()
          .map((e) => Boost.fromJson(e))
          .toList();
    } on DioException catch (e) {
      throw ServerException(
        message:
            e.response?.data?['message'] ??
            e.message ??
            'Failed to fetch boosts',
        statusCode: e.response?.statusCode,
      );
    }
  }

  /// Get user's boosts
  Future<List<Boost>> getUserBoosts(String userId) async {
    try {
      final response = await _dio.get(
        _url,
        queryParameters: {
          'user_id': 'eq.$userId',
          'order': 'created_at.desc',
          'limit': '50',
        },
        options: _headers,
      );

      final list = response.data as List<dynamic>;
      return list
          .cast<Map<String, dynamic>>()
          .map((e) => Boost.fromJson(e))
          .toList();
    } on DioException catch (e) {
      throw ServerException(
        message:
            e.response?.data?['message'] ??
            e.message ??
            'Failed to fetch user boosts',
        statusCode: e.response?.statusCode,
      );
    }
  }

  /// Count active boosts for a user (for rate limiting)
  Future<int> getActiveBoostCount(String userId) async {
    try {
      final now = DateTime.now().toUtc().toIso8601String();
      final response = await _dio.get(
        _url,
        queryParameters: {
          'select': 'count',
          'user_id': 'eq.$userId',
          'is_active': 'eq.true',
          'end_at': 'gt.$now',
        },
        options: Options(
          headers: {
            'apikey': _anonKey,
            'Authorization': 'Bearer $_anonKey',
            'Prefer': 'count=exact',
          },
        ),
      );

      final countHeader = response.headers.value('content-range');
      if (countHeader != null) {
        final parts = countHeader.split('/');
        return int.tryParse(parts.last) ?? 0;
      }
      return 0;
    } on DioException catch (_) {
      return 0;
    }
  }
}
