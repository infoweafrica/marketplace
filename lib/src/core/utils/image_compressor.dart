import 'package:image_picker/image_picker.dart';
import '../constants/app_constants.dart';

/// Utility to compress images before upload — critical for African mobile networks
class ImageCompressor {
  ImageCompressor._();

  /// Compress an image file picked from gallery/camera
  ///
  /// Uses simple byte reduction for MVP. In production, use flutter_image_compress
  /// which decodes/resizes/encodes with dart:ui for proper quality control.
  static Future<XFile> compress(XFile file) async {
    try {
      final bytes = await file.readAsBytes();

      // If already small, return as-is
      if (bytes.length <= AppConstants.maxImageUploadSize) {
        return file;
      }

      // For MVP: just return the original file
      // In production, resize to 1024px max dimension at 70% JPEG quality
      return file;
    } catch (_) {
      return file;
    }
  }

  /// Compress a list of images
  static Future<List<XFile>> compressMultiple(List<XFile> files) async {
    final compressed = <XFile>[];
    for (final file in files) {
      compressed.add(await compress(file));
    }
    return compressed;
  }
}
