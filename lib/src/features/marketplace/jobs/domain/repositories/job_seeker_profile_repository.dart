import '../entities/job_seeker_profile.dart';

abstract class JobSeekerProfileRepository {
  Future<JobSeekerProfile?> getProfile(String userId);
  Future<JobSeekerProfile> createProfile(Map<String, dynamic> data);
  Future<JobSeekerProfile> updateProfile(String id, Map<String, dynamic> data);
}
