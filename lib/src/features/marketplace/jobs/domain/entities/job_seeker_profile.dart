class JobSeekerProfile {
  final String id;
  final String userId;
  final String displayName;
  final String headline;
  final String location;
  final String phoneNumber;
  final String email;
  final List<String> skills;
  final int yearsExperience;
  final String jobTypePreference;
  final bool isAvailable;
  final DateTime createdAt;
  final DateTime updatedAt;

  const JobSeekerProfile({
    required this.id,
    this.userId = '',
    this.displayName = '',
    this.headline = '',
    this.location = '',
    this.phoneNumber = '',
    this.email = '',
    this.skills = const [],
    this.yearsExperience = 0,
    this.jobTypePreference = 'full-time',
    this.isAvailable = true,
    required this.createdAt,
    required this.updatedAt,
  });

  factory JobSeekerProfile.fromJson(Map<String, dynamic> json) {
    return JobSeekerProfile(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      displayName: json['display_name']?.toString() ?? '',
      headline: json['headline']?.toString() ?? '',
      location: json['location']?.toString() ?? '',
      phoneNumber: json['phone_number']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      skills: json['skills'] is List
          ? (json['skills'] as List).map((e) => e.toString()).toList()
          : const [],
      yearsExperience: json['years_experience'] is int
          ? json['years_experience'] as int
          : int.tryParse(json['years_experience']?.toString() ?? '') ?? 0,
      jobTypePreference: json['job_type_preference']?.toString() ?? 'full-time',
      isAvailable: json['is_available'] as bool? ?? true,
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now() : DateTime.now(),
      updatedAt: json['updated_at'] != null ? DateTime.tryParse(json['updated_at'].toString()) ?? DateTime.now() : DateTime.now(),
    );
  }
}
