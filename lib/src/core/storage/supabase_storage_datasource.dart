import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import '../constants/secrets.dart';
import '../errors/exceptions.dart';

/// Supabase Storage data source for image uploads
///
/// SECURITY NOTE: sends the signed-in user's Firebase ID token instead of
/// the shared anon key, so Storage bucket RLS policies can verify the real
/// uploader (e.g. only the owner of a product folder can write/delete there).
class SupabaseStorageDataSource {
  final Dio _dio;
  final String _supabaseUrl;
  final String _bucket;
  final String _anonKey;
  final bool _private;

  SupabaseStorageDataSource({
    required Dio dio,
    String? supabaseUrl,
    String? bucket,
    String? anonKey,
    // 'verification-documents' holds government ID scans and business
    // registration documents, so unlike avatars/products it's provisioned as
    // a private bucket (see migration 20260715000000). The public
    // ".../object/public/..." URL only ever resolves for public buckets, so
    // callers reading these documents back (admin_verifications_screen.dart)
    // must build the non-public object URL and attach their own bearer
    // token — this flag picks which URL shape uploadImage() returns.
    bool private = false,
  }) : _dio = dio,
       _supabaseUrl = supabaseUrl ?? Secrets.supabaseUrl,
       _bucket = bucket ?? 'products',
       _anonKey = anonKey ?? Secrets.supabaseAnonKey,
       _private = private;

  Future<String?> _currentUserToken() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    try {
      return await user.getIdToken();
    } catch (_) {
      return null;
    }
  }

  /// Upload a single image file to Supabase Storage
  Future<String> uploadImage(
    XFile image, {
    required String productId,
    int index = 0,
  }) async {
    try {
      final fileBytes = await image.readAsBytes();
      final firebaseUid = FirebaseAuth.instance.currentUser?.uid;
      if (firebaseUid == null) {
        throw const StorageException(
          message: 'You must be signed in to upload images.',
        );
      }
      final token = await _currentUserToken();
      final fileName =
          'products/$firebaseUid/$productId/image_${index}_${DateTime.now().millisecondsSinceEpoch}.${_getExtension(image.path)}';

      final response = await _dio.post(
        '$_supabaseUrl/storage/v1/object/$_bucket/$fileName',
        data: Stream.fromIterable([fileBytes]),
        options: Options(
          headers: {
            'apikey': _anonKey,
            'Content-Type': image.mimeType ?? 'image/jpeg',
            'Authorization': 'Bearer ${token ?? _anonKey}',
            'x-upsert': 'true',
          },
        ),
      );

      if (response.statusCode != 200 && response.statusCode != 201) {
        throw const StorageException(
          message: 'Failed to upload image to Supabase',
        );
      }

      return _getPublicUrl(fileName);
    } on DioException catch (e) {
      throw StorageException(
        message:
            e.response?.data?['message'] ??
            e.message ??
            'Failed to upload image',
      );
    }
  }

  /// Upload multiple images and return their public URLs
  Future<List<String>> uploadMultipleImages(
    List<XFile> images, {
    required String productId,
  }) async {
    final urls = <String>[];
    for (int i = 0; i < images.length; i++) {
      final url = await uploadImage(images[i], productId: productId, index: i);
      urls.add(url);
    }
    return urls;
  }

  /// Delete an image from Supabase Storage
  Future<void> deleteImage(String fileName) async {
    try {
      final token = await _currentUserToken();
      await _dio.delete(
        '$_supabaseUrl/storage/v1/object/$_bucket/$fileName',
        options: Options(
          headers: {
            'apikey': _anonKey,
            'Authorization': 'Bearer ${token ?? _anonKey}',
          },
        ),
      );
    } on DioException catch (e) {
      throw StorageException(message: e.message ?? 'Failed to delete image');
    }
  }

  /// Get the URL for an uploaded file. Private buckets omit the "/public"
  /// segment — that endpoint is only served for buckets marked public and
  /// otherwise 404s regardless of what Authorization header is attached.
  String _getPublicUrl(String fileName) {
    final segment = _private ? '' : 'public/';
    return '$_supabaseUrl/storage/v1/object/$segment$_bucket/$fileName';
  }

  /// Convert a full URL back to a file name for deletion
  String? getFileNameFromUrl(String url) {
    try {
      final uri = Uri.parse(url);
      final segments = uri.pathSegments;
      final bucketIndex = segments.indexOf(_bucket);
      if (bucketIndex >= 0 && bucketIndex < segments.length - 1) {
        return segments.sublist(bucketIndex + 1).join('/');
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  String _getExtension(String path) {
    final ext = path.split('.').last;
    return ext.isEmpty ? 'jpg' : ext;
  }
}

class StorageException extends AppException {
  const StorageException({
    required super.message,
    super.statusCode,
    super.code,
  });
}
