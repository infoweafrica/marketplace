import '../entities/job.dart';

abstract class JobRepository {
  Future<List<JobPost>> getJobs({
    String? jobType,
    String? location,
    int page = 1,
    int limit = 20,
  });
  Future<List<JobPost>> getEmployerJobs(String employerId);
  Future<JobPost?> getJobById(String id);
  Future<JobPost> createJobPost(Map<String, dynamic> data);
  Future<void> updateJobPost(String id, Map<String, dynamic> data);
  Future<void> deleteJobPost(String id);
  Future<List<JobApplication>> getApplications(String jobId);
  Future<List<JobApplication>> getApplicationsByApplicant(String applicantId);
  Future<JobApplication> applyForJob(Map<String, dynamic> data);
  Future<void> updateApplicationStatus(String applicationId, String status);
}
