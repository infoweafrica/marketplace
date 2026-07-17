import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../constants/secrets.dart';
import '../errors/exceptions.dart';

/// Supabase REST API data source (PostgREST)
///
/// Replaces Cloud Firestore for all CRUD operations.
///
/// SECURITY NOTE: Every request sends the *current signed-in user's* Firebase
/// ID token as the Authorization bearer, not the shared anon key. This lets
/// Supabase Row Level Security (configured via Third-Party Auth for Firebase)
/// identify who is actually making the request, so policies like
/// `auth.uid() = user_id` can enforce real per-user access control on the
/// database itself — not just in the app's UI.
///
/// If no user is signed in, requests fall back to the anon key, which should
/// only be permitted by RLS for genuinely public reads (e.g. browsing listings).
class SupabaseDatabaseDataSource {
  final Dio _dio;
  final String _supabaseUrl;
  final String _anonKey;

  SupabaseDatabaseDataSource({
    required Dio dio,
    String? supabaseUrl,
    String? anonKey,
  }) : _dio = dio,
       _supabaseUrl = supabaseUrl ?? Secrets.supabaseUrl,
       _anonKey = anonKey ?? Secrets.supabaseAnonKey;

  /// Returns the current user's Firebase ID token, or null if signed out.
  /// [forceRefresh] should be true before writes that matter (e.g. right
  /// after sign-in) to avoid using a stale/expired token.
  Future<String?> _currentUserToken({bool forceRefresh = false}) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    try {
      return await user.getIdToken(forceRefresh);
    } catch (_) {
      // If token refresh fails, fall back to anon (treated as signed-out by RLS).
      return null;
    }
  }

  Future<Options> _headers({bool withPrefer = true}) async {
    final token = await _currentUserToken();
    return Options(
      headers: {
        'apikey': _anonKey,
        'Authorization': 'Bearer ${token ?? _anonKey}',
        'Content-Type': 'application/json',
        if (withPrefer) 'Prefer': 'return=representation',
      },
    );
  }

  /// GET records from a table
  Future<List<Map<String, dynamic>>> fetch(
    String table, {
    List<String> columns = const ['*'],
    Map<String, String>? filters,
    String? orderBy,
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      final queryParams = <String, dynamic>{
        'select': columns.join(','),
        if (filters != null) ...filters,
        if (orderBy != null) 'order': orderBy,
        'limit': limit,
        'offset': offset,
      };

      final response = await _dio.get(
        '$_supabaseUrl/rest/v1/$table',
        queryParameters: queryParams,
        options: await _headers(withPrefer: false),
      );

      return (response.data as List<dynamic>).cast<Map<String, dynamic>>();
    } on DioException catch (e) {
      throw ServerException(
        message:
            e.response?.data?['message'] ?? e.message ?? 'Failed to fetch data',
        statusCode: e.response?.statusCode,
      );
    }
  }

  /// Fetch a single record by ID
  Future<Map<String, dynamic>?> fetchOne(
    String table,
    String id, {
    List<String> columns = const ['*'],
  }) async {
    try {
      final response = await _dio.get(
        '$_supabaseUrl/rest/v1/$table',
        queryParameters: {
          'select': columns.join(','),
          'id': 'eq.$id',
          'limit': 1,
        },
        options: await _headers(withPrefer: false),
      );

      final list = response.data as List<dynamic>;
      if (list.isEmpty) return null;
      return list.first as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ServerException(
        message:
            e.response?.data?['message'] ??
            e.message ??
            'Failed to fetch record',
        statusCode: e.response?.statusCode,
      );
    }
  }

  /// Insert a record
  Future<Map<String, dynamic>> insert(
    String table,
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await _dio.post(
        '$_supabaseUrl/rest/v1/$table',
        data: data,
        options: await _headers(),
      );

      final list = response.data as List<dynamic>;
      return list.first as Map<String, dynamic>;
    } on DioException catch (e) {
      final statusCode = e.response?.statusCode;
      final responseData = e.response?.data;
      // ignore: avoid_print
      print('INSERT ERROR: status=$statusCode data=$responseData');
      String userMsg;

      if (statusCode == 401 || statusCode == 403) {
        // RLS / auth error — likely Firebase Third Party Auth not configured
        final detail = responseData is Map ? responseData['message'] ?? '' : '$responseData';
        if (detail.toString().contains('violates row-level security')) {
          userMsg = 'Permission denied. Your account may not be fully linked to the database yet. '
              'Try signing out and back in, or contact support. (RLS policy rejected insert)';
        } else {
          userMsg = 'Authentication error ($statusCode). Try signing out and back in.';
        }
      } else if (statusCode == 400) {
        final detail = responseData is Map ? responseData['message'] ?? '' : '$responseData';
        if (detail.toString().contains('column') && detail.toString().contains('does not exist')) {
          userMsg = 'Database setup incomplete. A required field is missing from the database. '
              'Please contact the developer to run pending database migrations.';
        } else {
          userMsg = 'Bad request ($statusCode). Please check your inputs and try again.';
        }
      } else if (statusCode == 404) {
        userMsg = 'The database table was not found. Please contact support.';
      } else if (statusCode == 409) {
        print('409 ERROR: $responseData');
        userMsg = '$responseData';
      } else if (statusCode == 429) {
        userMsg = 'Too many requests. Please wait a moment and try again.';
      } else if (statusCode != null && statusCode >= 500) {
        userMsg = 'The database server encountered an error. Please try again later.';
      } else if (e.type == DioExceptionType.connectionTimeout ||
                 e.type == DioExceptionType.receiveTimeout ||
                 e.type == DioExceptionType.connectionError) {
        userMsg = 'No internet connection. Check your network and try again.';
      } else {
        userMsg = '${e.response?.data ?? e.message ?? 'Unknown error'}';
      }

      throw ServerException(
        message: userMsg,
        statusCode: statusCode,
      );
    }
  }

  /// Update a record
  Future<Map<String, dynamic>> update(
    String table,
    String id,
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await _dio.patch(
        '$_supabaseUrl/rest/v1/$table',
        queryParameters: {'id': 'eq.$id'},
        data: data,
        options: await _headers(),
      );

      final list = response.data as List<dynamic>;
      if (list.isEmpty) {
        throw const NotFoundException(message: 'Record not found');
      }
      return list.first as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ServerException(
        message:
            e.response?.data?['message'] ??
            e.message ??
            'Failed to update record',
        statusCode: e.response?.statusCode,
      );
    }
  }

  /// Update record(s) matched by arbitrary filters instead of primary key —
  /// needed where the value on hand (e.g. a payment gateway's transaction
  /// reference) isn't the row's own `id` column.
  Future<List<Map<String, dynamic>>> updateWhere(
    String table,
    Map<String, String> filters,
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await _dio.patch(
        '$_supabaseUrl/rest/v1/$table',
        queryParameters: filters,
        data: data,
        options: await _headers(),
      );
      return (response.data as List<dynamic>).cast<Map<String, dynamic>>();
    } on DioException catch (e) {
      throw ServerException(
        message:
            e.response?.data?['message'] ??
            e.message ??
            'Failed to update record',
        statusCode: e.response?.statusCode,
      );
    }
  }

  /// Delete a record
  Future<void> delete(String table, String id) async {
    try {
      await _dio.delete(
        '$_supabaseUrl/rest/v1/$table',
        queryParameters: {'id': 'eq.$id'},
        options: await _headers(withPrefer: false),
      );
    } on DioException catch (e) {
      throw ServerException(
        message:
            e.response?.data?['message'] ??
            e.message ??
            'Failed to delete record',
        statusCode: e.response?.statusCode,
      );
    }
  }

  /// Call a Postgres RPC function via PostgREST
  Future<dynamic> rpc(String functionName, {Map<String, dynamic>? params}) async {
    try {
      final response = await _dio.post(
        '$_supabaseUrl/rest/v1/rpc/$functionName',
        data: params ?? {},
        options: await _headers(withPrefer: false),
      );
      return response.data;
    } on DioException catch (e) {
      throw ServerException(
        message:
            e.response?.data?['message'] ??
            e.message ??
            'Failed to call RPC function $functionName',
        statusCode: e.response?.statusCode,
      );
    }
  }

  /// Count records matching filters
  Future<int> count(String table, {Map<String, String>? filters}) async {
    try {
      final headers = await _headers(withPrefer: false);
      headers.headers!['Prefer'] = 'count=exact';
      final response = await _dio.get(
        '$_supabaseUrl/rest/v1/$table',
        queryParameters: {'select': 'count', if (filters != null) ...filters},
        options: headers,
      );

      final countHeader = response.headers.value('content-range');
      if (countHeader != null) {
        final parts = countHeader.split('/');
        return int.tryParse(parts.last) ?? 0;
      }
      return 0;
    } on DioException catch (e) {
      throw ServerException(
        message:
            e.response?.data?['message'] ??
            e.message ??
            'Failed to count records',
        statusCode: e.response?.statusCode,
      );
    }
  }
}
