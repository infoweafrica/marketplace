import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';
import '../../domain/entities/job.dart';
import '../../domain/repositories/job_repository.dart';

class JobRepositoryImpl implements JobRepository {
  final SupabaseDatabaseDataSource _supabase;

  JobRepositoryImpl(this._supabase);

  static const _jobs = 'job_posts';
  static const _apps = 'job_applications';

  @override
  Future<List<JobPost>> getJobs({
    String? jobType,
    String? location,
    int page = 1,
    int limit = 20,
  }) async {
    final filters = <String, String>{
      'status': 'eq.active',
      'moderation_status': 'eq.approved',
    };
    if (jobType != null) filters['job_type'] = 'eq.$jobType';
    if (location != null) filters['location'] = 'ilike.%$location%';
    final rows = await _supabase.fetch(
      _jobs,
      filters: filters,
      orderBy: 'created_at.desc',
      limit: limit,
      offset: (page - 1) * limit,
    );
    print('JOB ROWS FROM SUPABASE: $rows');
    return rows.map((r) => JobPost.fromJson(r)).toList();
  }

  @override
  Future<List<JobPost>> getEmployerJobs(String employerId) async {
    final rows = await _supabase.fetch(
      _jobs,
      filters: {'employer_id': 'eq.$employerId', 'status': 'neq.deleted'},
      orderBy: 'created_at.desc',
    );
    return rows.map((r) => JobPost.fromJson(r)).toList();
  }

  @override
  Future<JobPost?> getJobById(String id) async {
    final row = await _supabase.fetchOne(_jobs, id);
    return row != null ? JobPost.fromJson(row) : null;
  }

  @override
  Future<JobPost> createJobPost(Map<String, dynamic> data) async {
    final row = await _supabase.insert(_jobs, {
      'currency': 'MWK',
      ...data,
      'status': 'active',
      'moderation_status': 'approved',
      'is_featured': false,
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    });
    return JobPost.fromJson(row);
  }

  @override
  Future<void> updateJobPost(String id, Map<String, dynamic> data) async {
    await _supabase.update(_jobs, id, {
      ...data,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  @override
  Future<void> deleteJobPost(String id) async {
    await _supabase.update(_jobs, id, {'status': 'deleted'});
  }

  @override
  Future<List<JobApplication>> getApplications(String jobId) async {
    final rows = await _supabase.fetch(
      _apps,
      filters: {'job_id': 'eq.$jobId'},
      orderBy: 'applied_at.desc',
    );
    return rows.map((r) => JobApplication.fromJson(r)).toList();
  }

  @override
  Future<List<JobApplication>> getApplicationsByApplicant(String applicantId) async {
    final rows = await _supabase.fetch(
      _apps,
      filters: {'applicant_id': 'eq.$applicantId'},
      orderBy: 'applied_at.desc',
    );
    return rows.map((r) => JobApplication.fromJson(r)).toList();
  }

  @override
  Future<JobApplication> applyForJob(Map<String, dynamic> data) async {
    final row = await _supabase.insert(_apps, {
      ...data,
      'applied_at': DateTime.now().toIso8601String(),
    });
    return JobApplication.fromJson(row);
  }

  @override
  Future<void> updateApplicationStatus(
    String applicationId,
    String status,
  ) async {
    await _supabase.update(_apps, applicationId, {
      'status': status,
      'reviewed_at': status != 'pending'
          ? DateTime.now().toIso8601String()
          : null,
    });
  }
}
