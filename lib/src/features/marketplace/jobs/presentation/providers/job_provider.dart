import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';
import '../../domain/entities/job.dart';
import '../../domain/repositories/job_repository.dart';
import '../../data/repositories/job_repository_impl.dart';

final jobRepositoryProvider = Provider<JobRepository>((ref) {
  return JobRepositoryImpl(SupabaseDatabaseDataSource(dio: Dio()));
});

final jobsProvider = FutureProvider.autoDispose<List<JobPost>>((ref) {
  return ref.watch(jobRepositoryProvider).getJobs();
});

final employerJobsProvider = FutureProvider.family<List<JobPost>, String>((
  ref,
  employerId,
) {
  return ref.watch(jobRepositoryProvider).getEmployerJobs(employerId);
});

final jobDetailProvider = FutureProvider.family<JobPost?, String>((ref, id) {
  return ref.watch(jobRepositoryProvider).getJobById(id);
});

final jobApplicationsProvider =
    FutureProvider.family<List<JobApplication>, String>((ref, jobId) {
      return ref.watch(jobRepositoryProvider).getApplications(jobId);
    });
final jobApplicationsByUserProvider =
    FutureProvider.family<List<JobApplication>, String>((ref, userId) {
      return ref.watch(jobRepositoryProvider).getApplicationsByApplicant(userId);
    });
