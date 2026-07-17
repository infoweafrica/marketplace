import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weafrica_marketplace/src/core/constants/secrets.dart';
import '../domain/ai_listing_result.dart';

/// Service that calls the Supabase Edge Function
/// which securely proxies requests to OpenAI.
class AISellerService {
  final Dio _dio;
  final String _functionUrl;

  AISellerService({
    required Dio dio,
    String? supabaseUrl,
  }) : _dio = dio,
       _functionUrl =
           '${supabaseUrl ?? Secrets.supabaseUrl}/functions/v1/generate-product-listing';

  /// Generate AI product listing content
  ///
  /// Returns [AIListingResult] with title, description, social posts, and hashtags.
  /// Throws [AIServiceException] on failure.
  Future<AIGenerationResponse> generateListing({
    required AIProductInput product,
    required String userId,
  }) async {
    try {
      final response = await _dio.post(
        _functionUrl,
        data: {
          'product': product.toJson(),
          'userId': userId,
        },
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'apikey': Secrets.supabaseAnonKey,
            'Authorization': 'Bearer ${Secrets.supabaseAnonKey}',
          },
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 10),
        ),
      );

      final body = response.data as Map<String, dynamic>;

      if (body['success'] == true && body['data'] != null) {
        final listing = AIListingResult.fromJson(
          body['data'] as Map<String, dynamic>,
        );
        final credits = AICreditsInfo.fromJson(body);

        return AIGenerationResponse(
          listing: listing,
          credits: credits,
        );
      }

      // Handle error from edge function
      throw AIServiceException(
        body['error']?.toString() ?? 'AI generation failed',
        creditsRemaining: (body['credits_remaining'] as num?)?.toInt(),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 402) {
        final body = e.response?.data as Map<String, dynamic>?;
        throw AIServiceException(
          body?['error']?.toString() ??
              'No AI credits remaining. Upgrade your plan.',
          creditsRemaining: (body?['credits_remaining'] as num?)?.toInt() ?? 0,
        );
      }
      throw AIServiceException(
        'Could not connect to AI service. Please check your connection.',
      );
    } on AIServiceException {
      rethrow;
    } catch (e) {
      throw AIServiceException('Something went wrong. Please try again.');
    }
  }
}

/// Combined response from AI generation
class AIGenerationResponse {
  final AIListingResult listing;
  final AICreditsInfo credits;

  const AIGenerationResponse({
    required this.listing,
    required this.credits,
  });
}

/// Custom exception for AI service errors
class AIServiceException implements Exception {
  final String message;
  final int? creditsRemaining;

  const AIServiceException(this.message, {this.creditsRemaining});

  @override
  String toString() => 'AIServiceException: $message';
}

// -- Riverpod Providers --

final aiSellerServiceProvider = Provider<AISellerService>((ref) {
  return AISellerService(dio: Dio());
});