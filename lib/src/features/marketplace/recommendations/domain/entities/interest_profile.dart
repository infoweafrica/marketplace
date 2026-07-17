
enum RecommendationSection { homeFeed, categoryPage, productDetail, searchResults }

class InterestProfile {
  final List<String> interests;
  final List<String> recentViews;
  final List<String> recentSearches;
  final double priceRangeMin;
  final double priceRangeMax;
  final List<String> excludedCategories;

  const InterestProfile({
    this.interests = const [],
    this.recentViews = const [],
    this.recentSearches = const [],
    this.priceRangeMin = 0,
    this.priceRangeMax = double.infinity,
    this.excludedCategories = const [],
  });

  InterestProfile copyWith({
    List<String>? interests,
    List<String>? recentViews,
    List<String>? recentSearches,
    double? priceRangeMin,
    double? priceRangeMax,
    List<String>? excludedCategories,
  }) {
    return InterestProfile(
      interests: interests ?? this.interests,
      recentViews: recentViews ?? this.recentViews,
      recentSearches: recentSearches ?? this.recentSearches,
      priceRangeMin: priceRangeMin ?? this.priceRangeMin,
      priceRangeMax: priceRangeMax ?? this.priceRangeMax,
      excludedCategories: excludedCategories ?? this.excludedCategories,
    );
  }
}
