class Job {
  final String id;
  final String title;
  final String description;
  final double salary;
  final String location;
  final String employerName;
  const Job({required this.id, this.title = '', this.description = '', this.salary = 0, this.location = '', this.employerName = ''});
}

class JobPost {
  final String id;
  final String title;
  final String description;
  final String salary;
  final String currency;
  final String location;
  final String category;
  final String status;
  final String employerId;
  final String companyName;
  final String jobType;
  final String moderationStatus;
  final bool isFeatured;
  final DateTime createdAt;
  final DateTime? expiresAt;

  const JobPost({
    required this.id,
    this.title = '',
    this.description = '',
    this.salary = '',
    this.currency = 'MWK',
    this.location = '',
    this.category = '',
    this.status = 'active',
    this.employerId = '',
    this.companyName = '',
    this.jobType = 'full-time',
    this.moderationStatus = 'pending',
    this.isFeatured = false,
    required this.createdAt,
    this.expiresAt,
  });

  bool get isExpired => expiresAt != null && expiresAt!.isBefore(DateTime.now());
  bool get isFilled => status == 'filled';
  bool get isDeleted => status == 'deleted';

  factory JobPost.fromJson(Map<String, dynamic> json) {
    return JobPost(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      salary: json['salary']?.toString() ?? '',
      currency: json['currency']?.toString() ?? 'MWK',
      location: json['location']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      status: json['status']?.toString() ?? 'active',
      employerId: json['employer_id']?.toString() ?? '',
      companyName: json['company_name']?.toString() ?? '',
      jobType: json['job_type']?.toString() ?? 'full-time',
      moderationStatus: json['moderation_status']?.toString() ?? 'pending',
      isFeatured: json['is_featured'] as bool? ?? false,
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now() : DateTime.now(),
      expiresAt: json['expires_at'] != null ? DateTime.tryParse(json['expires_at'].toString()) : null,
    );
  }
}

class JobApplication {
  final String id;
  final String jobId;
  final String applicantId;
  final String applicantName;
  final String email;
  final String phoneNumber;
  final String? cvUrl;
  final String coverLetter;
  final String message;
  final String status;
  final String? employerNotes;
  final DateTime? reviewedAt;
  final DateTime appliedAt;

  const JobApplication({
    required this.id,
    this.jobId = '',
    this.applicantId = '',
    this.applicantName = '',
    this.email = '',
    this.phoneNumber = '',
    this.cvUrl,
    this.coverLetter = '',
    this.message = '',
    this.status = 'pending',
    this.employerNotes,
    this.reviewedAt,
    required this.appliedAt,
  });

  factory JobApplication.fromJson(Map<String, dynamic> json) {
    return JobApplication(
      id: json['id']?.toString() ?? '',
      jobId: json['job_id']?.toString() ?? '',
      applicantId: json['applicant_id']?.toString() ?? '',
      applicantName: json['applicant_name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phoneNumber: json['phone_number']?.toString() ?? '',
      cvUrl: json['cv_url']?.toString(),
      coverLetter: json['cover_letter']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      status: json['status']?.toString() ?? 'pending',
      employerNotes: json['employer_notes']?.toString(),
      reviewedAt: json['reviewed_at'] != null ? DateTime.tryParse(json['reviewed_at'].toString()) : null,
      appliedAt: json['applied_at'] != null ? DateTime.tryParse(json['applied_at'].toString()) ?? DateTime.now() : DateTime.now(),
    );
  }
}