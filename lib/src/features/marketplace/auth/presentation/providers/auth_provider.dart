import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:weafrica_marketplace/src/core/errors/exceptions.dart';
import 'package:weafrica_marketplace/src/core/errors/failures.dart';
import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';
import 'package:weafrica_marketplace/src/core/storage/hive_boxes.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../data/datasources/auth_firebase_datasource.dart';
import '../../data/repositories/auth_repository_impl.dart';

final firebaseAuthProvider = Provider<FirebaseAuth>(
  (ref) => FirebaseAuth.instance,
);

final supabaseDatabaseDataSourceProvider = Provider<SupabaseDatabaseDataSource>(
  (ref) {
    return SupabaseDatabaseDataSource(dio: Dio());
  },
);

final authFirebaseDataSourceProvider = Provider<AuthFirebaseDataSource>((ref) {
  return AuthFirebaseDataSource(
    db: ref.watch(supabaseDatabaseDataSourceProvider),
  );
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    ref.watch(authFirebaseDataSourceProvider),
    Hive.box(HiveBoxes.authBox),
  );
});

final authStateProvider = StreamProvider<WeAfricaUser?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges;
});

final isAuthenticatedProvider = Provider<bool>((ref) {
  return ref.watch(authStateProvider).valueOrNull != null;
});

final currentUserProvider = Provider<WeAfricaUser?>((ref) {
  return ref.watch(authStateProvider).valueOrNull;
});

final userRoleProvider = Provider<UserRole>((ref) {
  final user = ref.watch(currentUserProvider);
  return user?.role ?? UserRole.buyer;
});

final userCountryProvider = Provider<String>((ref) {
  final user = ref.watch(currentUserProvider);
  return user?.countryCode ?? 'KE';
});

final userCurrencyProvider = Provider<String>((ref) {
  final user = ref.watch(currentUserProvider);
  return user?.currencyCode ?? 'MWK';
});

/// Convert raw exceptions to user-friendly messages.
/// Handles Firebase, custom AuthException, Dio network errors, Failure, and generic fallbacks.
String userFriendlyAuthError(Object e) {
  // 1. Firebase exceptions
  if (e is FirebaseAuthException) {
    return switch (e.code) {
      'invalid-phone-number' => 'The phone number format is invalid.',
      'too-many-requests' => 'Too many attempts. Please try again later.',
      'network-request-failed' => 'No internet connection. Check your network.',
      'session-expired' => 'Session expired. Please sign in again.',
      'invalid-verification-code' => 'The verification code is incorrect.',
      'invalid-credential' => 'Invalid credentials. Please try again.',
      'user-disabled' => 'This account has been disabled.',
      'user-not-found' => 'No account found with this information.',
      'wrong-password' => 'Incorrect password. Please try again.',
      'email-already-in-use' => 'An account already exists with this email.',
      'invalid-email' => 'Please enter a valid email address.',
      'operation-not-allowed' => 'This sign-in method is not enabled.',
      'weak-password' => 'Password is too weak. Use at least 6 characters.',
      _ => e.message ?? 'Sign-in failed. Please try again.',
    };
  }

  // 2. Project's custom AuthException
  if (e is AuthException) {
    return e.message;
  }

  // 3. Project's custom Failure
  if (e is Failure) {
    return e.message;
  }

  // 4. Any object with a .message property (ServerException, NetworkException, etc.)
  try {
    final object = e as dynamic;
    if (object.message is String && (object.message as String).isNotEmpty) {
      return object.message as String;
    }
  } catch (_) {}

  // 5. DioException (network errors)
  if (e is DioException) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError) {
      return 'No internet connection. Check your network.';
    }
    if (e.message != null && e.message!.isNotEmpty) {
      return e.message!;
    }
    return 'Network error. Please try again.';
  }

  // 6. Generic fallback
  final str = e.toString();
  if (str.contains('Instance of')) {
    return 'An unexpected error occurred. Please try again.';
  }
  return str;
}

enum AuthState { initial, loading, codeSent, authenticated, error }

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repository;
  String? _phoneNumber;
  String? _errorMessage;

  AuthNotifier(this._repository) : super(AuthState.initial);

  String? get phoneNumber => _phoneNumber;
  String? get errorMessage => _errorMessage;

  Future<void> sendOTP(String phone) async {
    state = AuthState.loading;
    _errorMessage = null;
    try {
      await _repository.verifyPhoneNumber(phone);
      _phoneNumber = phone;
      state = AuthState.codeSent;
    } catch (e) {
      _errorMessage = userFriendlyAuthError(e);
      state = AuthState.error;
    }
  }

  Future<WeAfricaUser?> verifyCode(String code) async {
    state = AuthState.loading;
    _errorMessage = null;
    try {
      final user = await _repository.verifyOTP(code);
      state = AuthState.authenticated;
      return user;
    } catch (e) {
      _errorMessage = userFriendlyAuthError(e);
      state = AuthState.error;
    }
    return null;
  }

  Future<WeAfricaUser?> signInWithGoogle() async {
    state = AuthState.loading;
    _errorMessage = null;
    try {
      final user = await _repository.signInWithGoogle();
      if (user != null) {
        state = AuthState.authenticated;
      } else {
        state = AuthState.initial;
      }
      return user;
    } catch (e) {
      _errorMessage = userFriendlyAuthError(e);
      state = AuthState.error;
    }
    return null;
  }

  Future<void> signOut() async {
    await _repository.signOut();
    state = AuthState.initial;
    _phoneNumber = null;
    _errorMessage = null;
  }

  void reset() {
    state = AuthState.initial;
    _phoneNumber = null;
    _errorMessage = null;
  }
}

final authNotifierProvider =
    StateNotifierProvider.autoDispose<AuthNotifier, AuthState>((ref) {
      return AuthNotifier(ref.watch(authRepositoryProvider));
    });