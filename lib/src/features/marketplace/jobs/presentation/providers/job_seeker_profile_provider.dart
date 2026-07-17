import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';
import '../../domain/entities/job_seeker_profile.dart';
import '../../domain/repositories/job_seeker_profile_repository.dart';
import '../../data/repositories/job_seeker_profile_repository_impl.dart';

final jobSeekerProfileRepositoryProvider = Provider<JobSeekerProfileRepository>((ref) {
  return JobSeekerProfileRepositoryImpl(SupabaseDatabaseDataSource(dio: Dio()));
});

final jobSeekerProfileProvider = FutureProvider.autoDispose.family<JobSeekerProfile?, String>((ref, userId) {
  return ref.watch(jobSeekerProfileRepositoryProvider).getProfile(userId);
});
