/// A curated, sensible list of service types — matches the comment on the
/// service_profiles.service_type column in supabase_schema_multi_role.sql.
class ServiceTypes {
  static const List<MapEntry<String, String>> all = [
    MapEntry('plumber', 'Plumber'),
    MapEntry('electrician', 'Electrician'),
    MapEntry('cleaner', 'Cleaner'),
    MapEntry('mechanic', 'Mechanic'),
    MapEntry('photographer', 'Photographer'),
    MapEntry('driver_service', 'Driver Service'),
    MapEntry('builder', 'Builder'),
    MapEntry('designer', 'Designer'),
    MapEntry('tutor', 'Tutor'),
    MapEntry('caterer', 'Caterer'),
    MapEntry('hairdresser', 'Hairdresser / Barber'),
    MapEntry('event_planner', 'Event Planner'),
    MapEntry('gardener', 'Gardener / Landscaper'),
    MapEntry('it_support', 'IT Support'),
    MapEntry('other', 'Other'),
  ];

  static String labelFor(String slug) =>
      all.firstWhere((e) => e.key == slug, orElse: () => MapEntry(slug, slug)).value;
}

class ServiceProfile {
  final String id;
  final String userId;
  final String serviceType;
  final String businessName;
  final String description;
  final double? hourlyRate;
  final double? dailyRate;
  final String currency;
  final String location;
  final String availability;
  final int experienceYears;
  final String? photoUrl;
  final bool isVerified;
  final bool isActive;
  final double rating;
  final int completedJobs;

  const ServiceProfile({
    required this.id,
    required this.userId,
    required this.serviceType,
    this.businessName = '',
    this.description = '',
    this.hourlyRate,
    this.dailyRate,
    this.currency = 'MWK',
    this.location = '',
    this.availability = 'weekdays',
    this.experienceYears = 0,
    this.photoUrl,
    this.isVerified = false,
    this.isActive = true,
    this.rating = 0,
    this.completedJobs = 0,
  });

  factory ServiceProfile.fromJson(Map<String, dynamic> json) => ServiceProfile(
        id: json['id']?.toString() ?? '',
        userId: json['user_id']?.toString() ?? '',
        serviceType: json['service_type']?.toString() ?? 'other',
        businessName: json['business_name']?.toString() ?? '',
        description: json['description']?.toString() ?? '',
        hourlyRate: (json['hourly_rate'] as num?)?.toDouble(),
        dailyRate: (json['daily_rate'] as num?)?.toDouble(),
        currency: json['currency']?.toString() ?? 'MWK',
        location: json['location']?.toString() ?? '',
        availability: json['availability']?.toString() ?? 'weekdays',
        experienceYears: (json['experience_years'] as num?)?.toInt() ?? 0,
        photoUrl: json['photo_url']?.toString(),
        isVerified: json['is_verified'] == true,
        isActive: json['is_active'] != false,
        rating: (json['rating'] as num?)?.toDouble() ?? 0,
        completedJobs: (json['completed_jobs'] as num?)?.toInt() ?? 0,
      );
}

class ServiceListing {
  final String id;
  final String providerId;
  final String? profileId;
  final String title;
  final String description;
  final double price;
  final String priceType; // fixed, hourly, daily, negotiable
  final String currency;
  final String category;
  final String location;
  final List<String> imageUrls;
  final bool isActive;
  final String moderationStatus;
  final DateTime? createdAt;

  // Convenience fields joined in from the provider's profile, when available.
  final String? providerName;
  final bool providerVerified;

  const ServiceListing({
    required this.id,
    required this.providerId,
    this.profileId,
    this.title = '',
    this.description = '',
    this.price = 0,
    this.priceType = 'fixed',
    this.currency = 'MWK',
    this.category = '',
    this.location = '',
    this.imageUrls = const [],
    this.isActive = true,
    this.moderationStatus = 'pending',
    this.createdAt,
    this.providerName,
    this.providerVerified = false,
  });

  factory ServiceListing.fromJson(Map<String, dynamic> json) => ServiceListing(
        id: json['id']?.toString() ?? '',
        providerId: json['provider_id']?.toString() ?? '',
        profileId: json['profile_id']?.toString(),
        title: json['title']?.toString() ?? '',
        description: json['description']?.toString() ?? '',
        price: (json['price'] as num?)?.toDouble() ?? 0,
        priceType: json['price_type']?.toString() ?? 'fixed',
        currency: json['currency']?.toString() ?? 'MWK',
        category: json['category']?.toString() ?? '',
        location: json['location']?.toString() ?? '',
        imageUrls: (json['image_urls'] as List?)?.map((e) => e.toString()).toList() ?? const [],
        isActive: json['is_active'] != false,
        moderationStatus: json['moderation_status']?.toString() ?? 'pending',
        createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'].toString()) : null,
      );
}

class ServiceBooking {
  final String id;
  final String listingId;
  final String providerId;
  final String customerId;
  final String status; // pending, confirmed, in_progress, completed, cancelled, disputed
  final DateTime? scheduledDate;
  final String? scheduledTime;
  final double? price;
  final String currency;
  final String customerNotes;
  final String providerNotes;
  final double? rating;
  final String? review;

  // Joined-in convenience fields for display.
  final String? listingTitle;
  final String? customerName;

  const ServiceBooking({
    required this.id,
    required this.listingId,
    required this.providerId,
    required this.customerId,
    this.status = 'pending',
    this.scheduledDate,
    this.scheduledTime,
    this.price,
    this.currency = 'MWK',
    this.customerNotes = '',
    this.providerNotes = '',
    this.rating,
    this.review,
    this.listingTitle,
    this.customerName,
  });

  factory ServiceBooking.fromJson(Map<String, dynamic> json) => ServiceBooking(
        id: json['id']?.toString() ?? '',
        listingId: json['listing_id']?.toString() ?? '',
        providerId: json['provider_id']?.toString() ?? '',
        customerId: json['customer_id']?.toString() ?? '',
        status: json['status']?.toString() ?? 'pending',
        scheduledDate: json['scheduled_date'] != null ? DateTime.tryParse(json['scheduled_date'].toString()) : null,
        scheduledTime: json['scheduled_time']?.toString(),
        price: (json['price'] as num?)?.toDouble(),
        currency: json['currency']?.toString() ?? 'MWK',
        customerNotes: json['customer_notes']?.toString() ?? '',
        providerNotes: json['provider_notes']?.toString() ?? '',
        rating: (json['rating'] as num?)?.toDouble(),
        review: json['review']?.toString(),
      );
}
