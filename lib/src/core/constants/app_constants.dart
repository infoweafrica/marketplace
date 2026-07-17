class AppConstants {
  AppConstants._();

  // App info - refined positioning
  static const String appName = 'WeAfrica';
  static const String appTagline = 'Fastest local marketplace in Africa';
  static const String appVersion = '1.0.0';

  // Launch positioning
  static const String positioning = 'Fastest local marketplace in Africa';
  static const String sellPromise =
      'List in 10 seconds. Chat by voice. Meet safely nearby.';

  // Trust Score defaults
  static const int defaultTrustScore = 50;
  static const int maxTrustScore = 100;

  // Urgent sale reasons
  static const List<String> urgentReasons = [
    'need_money_today',
    'moving_out',
    'must_sell_this_week',
  ];

  static const Map<String, String> urgentReasonLabels = {
    'need_money_today': 'Need money today',
    'moving_out': 'Moving out',
    'must_sell_this_week': 'Must sell this week',
  };

  static const Map<String, double> urgentRankingBoost = {
    'need_money_today': 1.5,
    'moving_out': 1.3,
    'must_sell_this_week': 1.2,
  };

  // Listing expiry
  static const int listingExpiryDays = 7;
  static const int listingArchiveDays = 14;
  static const int listingDeleteDays = 30;

  // Trust Score weights (seller)
  static const Map<String, int> trustScoreWeightsSeller = {
    'successful_deliveries': 30,
    'response_rate_90_plus': 25,
    'response_rate_below_50': -10,
    'verified_id': 20,
    'no_disputes_per_50': 15,
    'account_age_per_year': 5,
    'real_photos': 5,
    'cancellation': -5,
    'no_show': -10,
  };

  // Trust Score weights (buyer)
  static const Map<String, int> trustScoreWeightsBuyer = {
    'successful_pickups_per_10': 20,
    'on_time_80_plus': 15,
    'no_disputes': 15,
    'verified_id': 10,
    'cancellation': -5,
    'no_show': -10,
  };

  // No-show penalties
  static const Map<int, String> noShowPenalties = {
    1: 'warning',
    2: 'cannot_reserve_7_days',
    3: 'trust_frozen_14_days',
    4: 'suspended_30_days',
  };

  // Delivery risk levels
  static const Map<String, String> deliveryRiskLevels = {
    'high': 'Pickup + inspection recommended',
    'medium': 'Delivery OK with photos',
    'low': 'Delivery fine',
  };

  // Community flag reasons
  static const List<String> flagReasons = [
    'fake_scam',
    'already_sold',
    'wrong_category',
    'stock_photo',
    'prohibited',
    'spam',
  ];

  static const Map<int, String> flagThresholds = {
    3: 'flagged_for_review',
    5: 'auto_hidden',
    10: 'auto_deleted',
  };

  // Offline drafts
  static const int maxOfflineDrafts = 10;
  static const int offlineDraftExpiryDays = 7;

  // Lightweight mode
  static const int lightweightPageSize = 10;

  // Chat
  static const int voiceNoteMaxDurationSeconds = 120;
  static const double voiceNoteQuality = 0.5;

  // Supported currencies
  static const List<String> supportedCurrencies = [
    'KES', // Kenya
    'NGN', // Nigeria
    'GHS', // Ghana
    'UGX', // Uganda
    'TZS', // Tanzania
    'RWF', // Rwanda
    'MWK', // Malawi
    'ZMW', // Zambia
    'ZAR', // South Africa
    'USD', // International
  ];

  // Supported countries
  static const Map<String, String> countries = {
    'KE': 'Kenya',
    'NG': 'Nigeria',
    'GH': 'Ghana',
    'UG': 'Uganda',
    'TZ': 'Tanzania',
    'RW': 'Rwanda',
    'MW': 'Malawi',
    'ZM': 'Zambia',
    'ZA': 'South Africa',
  };

  // Country to currency mapping
  static const Map<String, String> countryCurrency = {
    'KE': 'KES',
    'NG': 'NGN',
    'GH': 'GHS',
    'UG': 'UGX',
    'TZ': 'TZS',
    'RW': 'RWF',
    'MW': 'MWK',
    'ZM': 'ZMW',
    'ZA': 'ZAR',
  };

  // Phone prefixes
  static const Map<String, String> countryPhonePrefix = {
    'KE': '+254',
    'NG': '+234',
    'GH': '+233',
    'UG': '+256',
    'TZ': '+255',
    'RW': '+250',
    'MW': '+265',
    'ZM': '+260',
    'ZA': '+27',
  };

  // Supported languages
  static const Map<String, String> supportedLanguages = {
    'en': 'English',
    'ny': 'Chichewa (Malawi)',
    'sw': 'Swahili (Kenya/Tanzania)',
    'zu': 'Zulu (South Africa)',
    'yo': 'Yoruba (Nigeria)',
    'fr': 'French (West/Central Africa)',
    'ar': 'Arabic (North Africa)',
  };

  // Monetization
  static const Map<String, double> promoPrices = {
    'promote_7_days': 2500.0,
    'urgent_badge': 500.0,
    'pro_seller_monthly': 5000.0,
  };

  static const Map<String, double> transactionFees = {
    'classified': 0.0,
    'marketplace': 0.05,
    'service': 0.05,
    'vehicle_above_1M': 0.02,
  };

  // Pagination
  static const int defaultPageSize = 20;
  static const int maxPageSize = 50;

  // Cache
  static const Duration productCacheDuration = Duration(hours: 24);
  static const Duration userCacheDuration = Duration(hours: 1);
  static const int maxCachedProducts = 500;

  // Search
  static const Duration searchDebounce = Duration(milliseconds: 300);
  static const int minSearchLength = 2;

  // Image
  static const int maxImageUploadSize = 5 * 1024 * 1024; // 5MB
  static const int maxImagesPerProduct = 5;
  static const int imageQuality = 70;
  static const int thumbnailWidth = 400;
  static const int thumbnailHeight = 400;

  // Order limits
  static const int maxCartItems = 20;
  static const double maxOrderAmount = 1000000;
  static const double minOrderAmount = 1;

  // Supabase table names
  static const String usersTable = 'users';
  static const String productsTable = 'products';
  static const String ordersTable = 'orders';
  static const String paymentsTable = 'payments';
  static const String categoriesTable = 'categories';
  static const String reviewsTable = 'reviews';
  static const String disputesTable = 'disputes';
  static const String chatsTable = 'chats';
  static const String messagesTable = 'messages';
  static const String communityFlagsTable = 'community_flags';
  static const String marketInsightsTable = 'market_insights';
  static const String offlineDraftsTable = 'offline_drafts';
  static const String safeMeetupPointsTable = 'safe_meetup_points';
  static const String noShowReportsTable = 'no_show_reports';

  // Supabase storage
  static const String storageBucket = 'products';
  static const String voiceNotesBucket = 'voice_notes';
  static const String chatImagesBucket = 'chat_images';

  /// Canonical marketplace categories: (slug, display label).
  ///
  /// IMPORTANT: the slug on the left is what gets stored as a product's
  /// `category` and what every category browse screen (e.g.
  /// ElectronicsScreen, VehiclesScreen...) filters on. If a product is saved
  /// with anything else — a typo, different casing, a free-typed label — it
  /// will not appear in any category screen. Always populate category
  /// pickers from this list rather than a free-text field.
  static const List<MapEntry<String, String>> productCategories = [
    MapEntry('electronics', 'Electronics'),
    MapEntry('vehicles', 'Vehicles'),
    MapEntry('fashion', 'Fashion'),
    MapEntry('phones-tablets', 'Phones & Tablets'),
    MapEntry('agriculture', 'Agriculture'),
    MapEntry('property', 'Property'),
    MapEntry('home-garden', 'Home & Garden'),
    MapEntry('health-beauty', 'Health & Beauty'),
    MapEntry('baby-kids', 'Baby & Kids'),
    MapEntry('secondhand', 'Secondhand'),
    MapEntry('services', 'Services'),
    MapEntry('freelancers', 'Freelancers'),
    MapEntry('construction', 'Construction'),
    MapEntry('mining-industrial', 'Mining & Industrial'),
    MapEntry('b2b', 'B2B'),
    MapEntry('education-training', 'Education & Training'),
    MapEntry('wholesale-marketplace', 'Wholesale Marketplace'),
    MapEntry('local-manufacturers', 'Local Manufacturers'),
    MapEntry('local-businesses', 'Local Businesses'),
    MapEntry('creators-influencers', 'Creators & Influencers'),
    MapEntry('ngos-community', 'NGOs & Community'),
    MapEntry('events', 'Events'),
    MapEntry('pets', 'Pets'),
    MapEntry('tourism-travel', 'Tourism & Travel'),
    MapEntry('drivers-delivery', 'Drivers & Delivery'),
    MapEntry('financial-services', 'Financial Services'),
    MapEntry('repairs-technicians', 'Repairs & Technicians'),
  ];
}
