/// AI-generated product listing content from WeAfrica AI Seller Assistant
class AIListingResult {
  final String title;
  final String description;
  final String shortDescription;
  final String facebookPost;
  final String whatsappPost;
  final List<String> hashtags;

  const AIListingResult({
    required this.title,
    required this.description,
    required this.shortDescription,
    required this.facebookPost,
    required this.whatsappPost,
    required this.hashtags,
  });

  factory AIListingResult.fromJson(Map<String, dynamic> json) {
    return AIListingResult(
      title: (json['title'] as String?)?.trim() ?? '',
      description: (json['description'] as String?)?.trim() ?? '',
      shortDescription: (json['short_description'] as String?)?.trim() ?? '',
      facebookPost: (json['facebook_post'] as String?)?.trim() ?? '',
      whatsappPost: (json['whatsapp_post'] as String?)?.trim() ?? '',
      hashtags: (json['hashtags'] as List<dynamic>?)
              ?.map((e) => e.toString().trim())
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'short_description': shortDescription,
      'facebook_post': facebookPost,
      'whatsapp_post': whatsappPost,
      'hashtags': hashtags,
    };
  }

  /// Convenience: Get hashtags as a single space-separated string
  String get hashtagsString => hashtags.join(' ');

  @override
  String toString() =>
      'AIListingResult(title: $title, hashtags: ${hashtags.length})';
}

/// Input data for AI generation request
class AIProductInput {
  final String name;
  final String category;
  final String condition;
  final double price;
  final String location;

  const AIProductInput({
    required this.name,
    required this.category,
    this.condition = 'New',
    required this.price,
    this.location = '',
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'category': category,
      'condition': condition,
      'price': 'MWK ${price.toStringAsFixed(0)}',
      'location': location,
    };
  }
}

/// Credentials info returned from the edge function
class AICreditsInfo {
  final int creditsRemaining;
  final int tokensUsed;

  const AICreditsInfo({
    required this.creditsRemaining,
    required this.tokensUsed,
  });

  factory AICreditsInfo.fromJson(Map<String, dynamic> json) {
    return AICreditsInfo(
      creditsRemaining: (json['credits_remaining'] as num?)?.toInt() ?? 0,
      tokensUsed: (json['tokens_used'] as num?)?.toInt() ?? 0,
    );
  }
}