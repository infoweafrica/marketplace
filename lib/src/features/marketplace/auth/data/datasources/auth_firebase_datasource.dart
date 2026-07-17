import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth/firebase_auth.dart' as ff;
import 'package:flutter/foundation.dart';
import 'package:weafrica_marketplace/src/core/errors/exceptions.dart';
import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';
import 'package:weafrica_marketplace/src/features/marketplace/notifications/presentation/services/notification_service.dart';
import '../../domain/entities/user.dart';

class AuthFirebaseDataSource {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final SupabaseDatabaseDataSource _db;

  /// Holds the [ConfirmationResult] from web's signInWithPhoneNumber()
  /// so it can be confirmed later in verifyOTP().
  ConfirmationResult? _confirmationResult;
  String? _verificationId;

  AuthFirebaseDataSource({SupabaseDatabaseDataSource? db})
      : _db = db ?? SupabaseDatabaseDataSource(dio: Dio());

  ff.User? get currentUser => _auth.currentUser;

  Stream<WeAfricaUser?> authStateChanges() {
    return _auth.authStateChanges().map((firebaseUser) {
      if (firebaseUser == null) return null;
      return _mapFirebaseUser(firebaseUser);
    });
  }

  /// Fetch user document from Supabase public.users (Firebase UID = public.users.id)
  Future<Map<String, dynamic>?> getUserDocument(String uid) async {
    try {
      return await _db.fetchOne('users', uid);
    } catch (_) {
      return null;
    }
  }

  WeAfricaUser _mapFirebaseUser(ff.User firebaseUser) {
    return WeAfricaUser(
      uid: firebaseUser.uid,
      phoneNumber: firebaseUser.phoneNumber ?? '',
      displayName: firebaseUser.displayName,
      email: firebaseUser.email,
      photoUrl: firebaseUser.photoURL,
      createdAt: firebaseUser.metadata.creationTime ?? DateTime.now(),
      lastLoginAt: firebaseUser.metadata.lastSignInTime,
    );
  }

  WeAfricaUser mapToUser(Map<String, dynamic>? doc) {
    if (doc == null) {
      final fb = _auth.currentUser;
      if (fb == null) throw const AuthException(message: 'No user logged in');
      return _mapFirebaseUser(fb);
    }
    return WeAfricaUser.fromJson(doc);
  }

  Future<WeAfricaUser> signInWithEmail(String email, String password) async {
    final result = await _auth.signInWithEmailAndPassword(email: email, password: password);
    var doc = await getUserDocument(result.user!.uid);
    if (doc == null) {
      await updateUserProfile(result.user!.uid, {
        'email': result.user!.email,
        'display_name': result.user!.displayName,
      });
      doc = await getUserDocument(result.user!.uid);
    }
    return mapToUser(doc);
  }

  Future<WeAfricaUser> signUpWithEmail(String email, String password, String name) async {
    final result = await _auth.createUserWithEmailAndPassword(email: email, password: password);
    await result.user!.updateDisplayName(name);
    await updateUserProfile(result.user!.uid, {
      'email': email,
      'display_name': name,
    });
    return _mapFirebaseUser(result.user!);
  }

  Future<void> signOut() async => await _auth.signOut();

  /// Soft-deletes the user's app data and tries to remove their Firebase Auth
  /// identity. Firebase requires a *recent* sign-in to hard-delete the auth
  /// account, so that part is best-effort: if it fails, the row is still
  /// marked deleted and the caller should still sign the user out.
  ///
  /// Returns true if the Firebase Auth account was actually removed.
  Future<bool> deleteAccount(String uid) async {
    await updateUserProfile(uid, {
      'deleted_at': DateTime.now().toIso8601String(),
    });
    try {
      await _auth.currentUser?.delete();
      return true;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') return false;
      rethrow;
    }
  }

  Future<void> verifyPhoneNumber(String phoneNumber) async {
    if (kIsWeb) {
      // Web: Firebase phone auth uses signInWithPhoneNumber()
      _confirmationResult = await _auth.signInWithPhoneNumber(phoneNumber);
    } else {
      // Android / iOS: use verifyPhoneNumber with callbacks
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted: (credential) async {
          await _auth.signInWithCredential(credential);
        },
        verificationFailed: (e) {
          debugPrint('Phone verification failed: ${e.code} ${e.message}');
        },
        codeSent: (verificationId, __) {
          _verificationId = verificationId;
        },
        codeAutoRetrievalTimeout: (verificationId) {
          _verificationId = verificationId;
        },
      );
    }
  }

  Future<WeAfricaUser> verifyOTP(String smsCode) async {
    if (kIsWeb) {
      // Web: confirm the code with the stored ConfirmationResult
      if (_confirmationResult == null) {
        throw const AuthException(message: 'No verification in progress. Please request a code first.');
      }
      final credential = await _confirmationResult!.confirm(smsCode);
      final user = credential.user;
      if (user == null) throw const AuthException(message: 'Verification failed');
      _confirmationResult = null; // clear after success
      return _mapFirebaseUser(user);
    } else {
      if (_verificationId == null) {
        throw const AuthException(
          message: 'No verification in progress. Please request a code first.',
          code: 'missing-verification-id',
        );
      }
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: smsCode,
      );
      final result = await _auth.signInWithCredential(credential);
      final user = result.user;
      if (user == null) throw const AuthException(message: 'Verification failed');
      _verificationId = null;
      return _mapFirebaseUser(user);
    }
  }

  Future<WeAfricaUser> signInWithGoogle() async {
    if (kIsWeb) {
      final provider = GoogleAuthProvider();
      final result = await _auth.signInWithPopup(provider);
      return _mapFirebaseUser(result.user!);
    } else {
      final googleProvider = GoogleAuthProvider();
      final result = await _auth.signInWithProvider(googleProvider);
      return _mapFirebaseUser(result.user!);
    }
  }

  Future<void> signOutGoogle() async => await _auth.signOut();

  /// Update a row in Supabase public.users
  /// Uses Firebase UID as the row id (public.users.id = firebase uid)
  Future<void> updateUserProfile(String uid, Map<String, dynamic> data) async {
    // Try update first
    final existing = await _db.fetchOne('users', uid);
    if (existing != null) {
      await _db.update('users', uid, data);
    } else {
      // Insert if doesn't exist yet — this is the one reliable place that
      // fires exactly once per real new user, regardless of which sign-up
      // path (email or phone) created them.
      await _db.insert('users', {
        'firebase_uid': uid,
        ...data,
      });
      try {
        await NotificationService(_db).welcomeUser(uid, data['display_name']?.toString() ?? 'there');
      } catch (_) {
        // Welcome message is a nice-to-have — never block signup on it.
      }
    }
  }

  /// Increment total_listings count for a user
  Future<void> incrementListingCount(String uid) async {
    try {
      final user = await _db.fetchOne('users', uid);
      if (user != null) {
        final current = (user['total_listings'] as num?)?.toInt() ?? 0;
        await _db.update('users', uid, {'total_listings': current + 1});
      } else {
        await _db.insert('users', {
          'firebase_uid': uid,
          'total_listings': 1,
        });
      }
    } catch (_) {
      // Silently fail
    }
  }

  Future<void> updateFcmToken(String uid, String token) async {
    await updateUserProfile(uid, {'fcm_token': token});
  }

  Future<bool> isPhoneRegistered(String phone) async {
    final rows = await _db.fetch(
      'users',
      filters: {'phone_number': 'eq.$phone'},
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<void> insertUserRole(String uid, String role) async {
    try {
      await _db.insert('user_roles', {
        'user_id': uid,
        'role': role,
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      // 23505 = unique constraint violation. The user already has this
      // role (e.g. from a prior attempt that failed at a later step) —
      // that's fine, activating a role you already have should succeed.
      if (e.toString().contains('23505')) {
        return;
      }
      rethrow;
    }
  }

  Future<void> createRoleProfile(String uid, String role, Map<String, dynamic> data) async {
    await _db.insert('${role}_profiles', {
      'user_id': uid,
      ...data,
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  Future<bool> userHasRole(String uid, String role) async {
    final rows = await _db.fetch(
      'user_roles',
      filters: {
        'user_id': 'eq.$uid',
        'role': 'eq.$role',
      },
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<List<String>> getUserRoles(String uid) async {
    final rows = await _db.fetch(
      'user_roles',
      columns: ['role'],
      filters: {'user_id': 'eq.$uid'},
      limit: 50,
    );
    if (rows.isEmpty) return ['buyer'];
    final roles = rows
        .map((r) => (r['role'] as String?)?.trim())
        .whereType<String>()
        .where((r) => r.isNotEmpty)
        .toSet()
        .toList();
    if (!roles.contains('buyer')) roles.add('buyer');
    return roles;
  }

  Future<void> insertRoleApproval(String uid, String role) async {
    await _db.insert('role_approvals', {
      'user_id': uid,
      'role': role,
      'status': 'pending',
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    });
  }
}