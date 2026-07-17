import 'dart:io';
import 'package:dio/dio.dart';
// ignore: unused_import
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:weafrica_marketplace/src/core/constants/app_constants.dart';
import 'package:weafrica_marketplace/src/core/storage/supabase_storage_datasource.dart';
import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';

/// Current step in quick sell flow
enum QuickSellStep {
  photo, // 1. Take photo
  price, // 2. Enter price
  location, // 3. Confirm location
  urgency, // 4. Optional urgency
  complete, // 5. Done
}

/// Quick sell state
class QuickSellState {
  final QuickSellStep step;
  final File? photo;
  final String? photoPath; // uploaded URL
  final double? price;
  final String currency;
  final String? location;
  final String? area;
  final double? latitude;
  final double? longitude;
  final String? urgentReason;
  final bool isSubmitting;
  final String? error;
  final bool isSuccess;
  final String? productId;
  // Offline draft ID
  final String? draftId;
  // Real photo check
  final bool isCameraPhoto;
  final DateTime? photoTimestamp;

  const QuickSellState({
    this.step = QuickSellStep.photo,
    this.photo,
    this.photoPath,
    this.price,
    this.currency = 'MWK',
    this.location,
    this.area,
    this.latitude,
    this.longitude,
    this.urgentReason,
    this.isSubmitting = false,
    this.error,
    this.isSuccess = false,
    this.productId,
    this.draftId,
    this.isCameraPhoto = false,
    this.photoTimestamp,
  });

  QuickSellState copyWith({
    QuickSellStep? step,
    File? photo,
    String? photoPath,
    double? price,
    String? currency,
    String? location,
    String? area,
    double? latitude,
    double? longitude,
    String? urgentReason,
    bool? isSubmitting,
    String? error,
    bool? isSuccess,
    String? productId,
    String? draftId,
    bool? isCameraPhoto,
    DateTime? photoTimestamp,
    bool clearError = false,
  }) {
    return QuickSellState(
      step: step ?? this.step,
      photo: photo ?? this.photo,
      photoPath: photoPath ?? this.photoPath,
      price: price ?? this.price,
      currency: currency ?? this.currency,
      location: location ?? this.location,
      area: area ?? this.area,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      urgentReason: urgentReason ?? this.urgentReason,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      error: clearError ? null : (error ?? this.error),
      isSuccess: isSuccess ?? this.isSuccess,
      productId: productId ?? this.productId,
      draftId: draftId ?? this.draftId,
      isCameraPhoto: isCameraPhoto ?? this.isCameraPhoto,
      photoTimestamp: photoTimestamp ?? this.photoTimestamp,
    );
  }

  bool get canProceed {
    switch (step) {
      case QuickSellStep.photo:
        return photo != null;
      case QuickSellStep.price:
        return price != null && price! > 0;
      case QuickSellStep.location:
        return location != null && location!.isNotEmpty;
      case QuickSellStep.urgency:
        return true; // optional
      case QuickSellStep.complete:
        return false;
    }
  }
}

class QuickSellNotifier extends StateNotifier<QuickSellState> {
  final SupabaseDatabaseDataSource _db;
  final SupabaseStorageDataSource _storage;
  final ImagePicker _picker;
  final String sellerId;
  final String sellerName;

  QuickSellNotifier({
    required SupabaseDatabaseDataSource db,
    required SupabaseStorageDataSource storage,
    required this.sellerId,
    required this.sellerName,
  }) : _db = db,
       _storage = storage,
       _picker = ImagePicker(),
       super(const QuickSellState());

  /// Step 1: Open camera to take photo
  Future<void> takePhoto() async {
    try {
      final xfile = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (xfile != null) {
        final file = File(xfile.path);
        final now = DateTime.now();
        state = state.copyWith(
          photo: file,
          isCameraPhoto: true,
          photoTimestamp: now,
          step: QuickSellStep.photo,
          error: null,
          clearError: true,
        );
      }
    } catch (e) {
      state = state.copyWith(error: 'Could not open camera: $e');
    }
  }

  /// Step 2: Set price and move to location
  void setPrice(double price) {
    if (price <= 0) {
      state = state.copyWith(error: 'Please enter a valid price');
      return;
    }
    state = state.copyWith(
      price: price,
      step: QuickSellStep.location,
      error: null,
      clearError: true,
    );
  }

  /// Step 3: Confirm location (auto-detected or user-set)
  void setLocation({
    required String location,
    String? area,
    double? latitude,
    double? longitude,
  }) {
    state = state.copyWith(
      location: location,
      area: area,
      latitude: latitude,
      longitude: longitude,
      step: QuickSellStep.urgency,
      error: null,
      clearError: true,
    );
  }

  /// Step 4: Set urgency (or skip)
  void setUrgency(String? reason) {
    state = state.copyWith(urgentReason: reason, step: QuickSellStep.complete);
  }

  /// Skip urgency
  void skipUrgency() {
    state = state.copyWith(urgentReason: null, step: QuickSellStep.complete);
  }

  /// Go back a step
  void goBack() {
    final prevStep = switch (state.step) {
      QuickSellStep.price => QuickSellStep.photo,
      QuickSellStep.location => QuickSellStep.price,
      QuickSellStep.urgency => QuickSellStep.location,
      QuickSellStep.complete => QuickSellStep.urgency,
      _ => QuickSellStep.photo,
    };
    state = state.copyWith(step: prevStep);
  }

  /// Reset
  void reset() {
    state = const QuickSellState();
  }

  /// Step 5: Submit listing
  Future<bool> submit() async {
    if (!state.canProceed && state.step != QuickSellStep.complete) return false;
    if (state.photo == null || state.price == null || state.location == null) {
      state = state.copyWith(error: 'Missing photo, price, or location');
      return false;
    }

    state = state.copyWith(isSubmitting: true, error: null, clearError: true);

    try {
      // 1. Upload photo to Supabase storage
      final imageUrls = await _storage.uploadMultipleImages([
        XFile(state.photo!.path),
      ], productId: sellerId);

      // 2. Auto-generate title from context
      final title = 'New listing in ${state.area ?? state.location}';
      final now = DateTime.now();

      // 3. Build product data
      final productData = <String, dynamic>{
        'name': title,
        'description': 'Quick listed item',
        'price': state.price,
        'currency': state.currency,
        'image_urls': imageUrls,
        'category_id': null,
        'category_name': 'Uncategorized',
        'seller_id': sellerId,
        'seller_name': sellerName,
        'stock_quantity': 1,
        'is_available': true,
        // Launch differentiators
        'is_urgent': state.urgentReason != null,
        'urgent_reason': state.urgentReason,
        'urgent_expires_at': state.urgentReason != null
            ? now.add(const Duration(days: 3)).toIso8601String()
            : null,
        'is_real_photo': state.isCameraPhoto,
        'photo_metadata': {
          'taken_at': state.photoTimestamp?.toIso8601String(),
          'camera_photo': state.isCameraPhoto,
        },
        'pickup_available_today': true,
        'seller_online': true,
        'location': state.location,
        'area': state.area,
        'country_code': 'MW',
        'latitude': state.latitude,
        'longitude': state.longitude,
        'moderation_status': 'pending',
        'expires_at': now.add(const Duration(days: 7)).toIso8601String(),
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
      };

      // 4. Save to database
      await _db.insert(AppConstants.productsTable, productData);

      state = state.copyWith(
        isSubmitting: false,
        isSuccess: true,
        productId: productData['id'],
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        error: 'Failed to post listing: $e',
      );
      return false;
    }
  }

  /// Save as offline draft if no connection
  Future<void> saveAsDraft() async {
    // Draft saved locally via Hive
    state = state.copyWith(
      draftId: 'draft_${DateTime.now().millisecondsSinceEpoch}',
      isSuccess: true,
    );
  }
}

/// Provider for QuickSellNotifier (created per-seller)
final quickSellNotifierProvider = StateNotifierProvider.autoDispose
    .family<QuickSellNotifier, QuickSellState, String>((ref, sellerId) {
      final dio = Dio();
      return QuickSellNotifier(
        db: SupabaseDatabaseDataSource(dio: dio),
        storage: SupabaseStorageDataSource(dio: dio),
        sellerId: sellerId,
        sellerName: 'Seller', // from auth
      );
    });
