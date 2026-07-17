import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../constants/secrets.dart';
import '../errors/exceptions.dart';

/// Supabase Storage REST API data source.
///
/// Uploads files directly to Supabase Storage buckets via the REST API.
/// Works cross-platform (web, Android, iOS) by sending raw bytes.
///
/// SECURITY NOTE: sends the signed-in user's Firebase ID token so Storage
/// bucket policies (configured via Supabase's Firebase Third-Party Auth) can
/// verify who is uploading/deleting, instead of trusting the shared anon key.
class SupabaseStorageDataSource {
  final Dio _dio;
  final String _supabaseUrl;
  final String _anonKey;

  SupabaseStorageDataSource({
    required Dio dio,
    String? supabaseUrl,
    String? anonKey,
  }) : _dio = dio,
       _supabaseUrl = supabaseUrl ?? Secrets.supabaseUrl,
       _anonKey = anonKey ?? Secrets.supabaseAnonKey;

  Future<String?> _currentUserToken() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    try {
      return await user.getIdToken();
    } catch (_) {
      return null;
    }
  }

  /// Upload a file (as bytes) to a Supabase Storage bucket.
  ///
  /// [bucket] – the storage bucket name (e.g. "avatars", "products")
  /// [path] – the file path within the bucket (e.g. "profile_photos/uid_123.jpg")
  /// [bytes] – raw file bytes
  /// [contentType] – MIME type (default: "image/jpeg")
  /// [upsert] – whether to overwrite an existing file at the same path
  ///
  /// Returns the public URL of the uploaded file.
  Future<String> uploadBytes({
    required String bucket,
    required String path,
    required Uint8List bytes,
    String contentType = 'image/jpeg',
    bool upsert = false,
  }) async {
    try {
      final url = '$_supabaseUrl/storage/v1/object/$bucket/$path';
      final token = await _currentUserToken();

      final response = await _dio.post(
        url,
        data: bytes,
        options: Options(
          headers: {
            'apikey': _anonKey,
            'Authorization': 'Bearer ${token ?? _anonKey}',
            'Content-Type': contentType,
            'x-upsert': upsert.toString(),
          },
        ),
      );

      if (response.statusCode != 200) {
        throw ServerException(
          message: 'Upload failed with status ${response.statusCode}',
          statusCode: response.statusCode,
        );
      }

      // Build the public URL
      return '$_supabaseUrl/storage/v1/object/public/$bucket/$path';
    } on DioException catch (e) {
      throw ServerException(
        message:
            e.response?.data?['message'] ??
            e.response?.data?['error'] ??
            e.message ??
            'Failed to upload file to Supabase Storage',
        statusCode: e.response?.statusCode,
      );
    }
  }

  /// Delete a file from a Supabase Storage bucket.
  Future<void> delete({
    required String bucket,
    required String path,
  }) async {
    try {
      final url = '$_supabaseUrl/storage/v1/object/$bucket/$path';
      final token = await _currentUserToken();

      await _dio.delete(
        url,
        options: Options(
          headers: {
            'apikey': _anonKey,
            'Authorization': 'Bearer ${token ?? _anonKey}',
          },
        ),
      );
    } on DioException catch (e) {
      throw ServerException(
        message:
            e.response?.data?['message'] ??
            e.message ??
            'Failed to delete file from Supabase Storage',
        statusCode: e.response?.statusCode,
      );
    }
  }
}
