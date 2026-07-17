import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';

/// Manages AI credits state for the current user
class AICreditsNotifier extends StateNotifier<AICreditsState> {
  final SupabaseDatabaseDataSource _db;
  final String _userId;

  AICreditsNotifier(this._db, this._userId)
    : super(const AICreditsState.initial());

  /// Fetch current credits from Supabase
  Future<void> fetchCredits() async {
    state = state.copyWith(isLoading: true);
    try {
      final rows = await _db.fetch(
        'ai_credits',
        filters: {'user_id': 'eq.$_userId'},
        limit: 1,
      );

      if (rows.isNotEmpty) {
        final credits = (rows.first['credits'] as num?)?.toInt() ?? 0;
        state = state.copyWith(credits: credits, isLoading: false);
      } else {
        // No credits row yet — user gets default 3 free credits
        state = state.copyWith(credits: 3, isLoading: false);
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load credits',
      );
    }
  }
}

class AICreditsState {
  final int credits;
  final bool isLoading;
  final String? error;

  const AICreditsState({
    required this.credits,
    required this.isLoading,
    this.error,
  });

  const AICreditsState.initial()
    : credits = 0,
      isLoading = false,
      error = null;

  AICreditsState copyWith({
    int? credits,
    bool? isLoading,
    String? error,
  }) {
    return AICreditsState(
      credits: credits ?? this.credits,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

// -- Provider Factory --

/// Creates a family provider keyed by userId
final aiCreditsProvider = StateNotifierProvider.family<AICreditsNotifier, AICreditsState, String>(
  (ref, userId) {
    return AICreditsNotifier(
      SupabaseDatabaseDataSource(dio: Dio()),
      userId,
    );
  },
);