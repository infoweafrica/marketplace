import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';
import '../../domain/entities/job_seeker_profile.dart';
import '../../domain/repositories/job_seeker_profile_repository.dart';

class JobSeekerProfileRepositoryImpl implements JobSeekerProfileRepository {
  final SupabaseDatabaseDataSource _supabase;

  JobSeekerProfileRepositoryImpl(this._supabase);

  static const _table = 'job_seeker_profiles';

  @override
  Future<JobSeekerProfile?> getProfile(String userId) async {
    final rows = await _supabase.fetch(
      _table,
      filters: {'user_id': 'eq.$userId'},
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return JobSeekerProfile.fromJson(rows.first);
  }

  @override
  Future<JobSeekerProfile> createProfile(Map<String, dynamic> data) async {
    final row = await _supabase.insert(_table, {
      ...data,
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    });
    return JobSeekerProfile.fromJson(row);
  }

  @override
  Future<JobSeekerProfile> updateProfile(String id, Map<String, dynamic> data) async {
    final row = await _supabase.update(_table, id, {
      ...data,
      'updated_at': DateTime.now().toIso8601String(),
    });
    return JobSeekerProfile.fromJson(row);
  }
}
