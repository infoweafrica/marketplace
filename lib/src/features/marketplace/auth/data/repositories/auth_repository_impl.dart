import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException;
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:weafrica_marketplace/src/core/errors/exceptions.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_firebase_datasource.dart';

/// Extracts a human-readable message from any exception.
String _extractMessage(Object e) {
  if (e is AuthException) return e.message;
  if (e is FirebaseAuthException)
    return e.message ?? 'Sign-in failed. Please try again.';
  // Try .message on any object
  try {
    final obj = e as dynamic;
    if (obj.message is String && (obj.message as String).isNotEmpty) {
      return obj.message as String;
    }
  } catch (_) {}
  return 'An unexpected error occurred. Please try again.';
}

class AuthRepositoryImpl implements AuthRepository {
  final AuthFirebaseDataSource _firebaseDataSource;
  final Box _authBox;

  StreamController<WeAfricaUser?>? _userController;
  StreamSubscription? _firebaseSubscription;

  AuthRepositoryImpl(this._firebaseDataSource, this._authBox);

  @override
  Stream<WeAfricaUser?> get authStateChanges {
    _userController ??= StreamController<WeAfricaUser?>.broadcast(
      onListen: () {
        _loadCachedUser().then((user) {
          if (user != null && !_userController!.isClosed) {
            _userController!.add(user);
          }
        });

        _firebaseSubscription = _firebaseDataSource
            .authStateChanges()
            .asyncMap((weAfricaUser) async {
              if (weAfricaUser == null) {
                await _authBox.clear();
                return null;
              }
              try {
                final userDoc = await _firebaseDataSource.getUserDocument(
                  weAfricaUser.uid,
                );
                final user = _firebaseDataSource.mapToUser(userDoc);

                // activeRoles has no column on public.users — it only ever
                // lived in public.user_roles. Re-deriving it from cache here
                // (as this used to do) meant logging out cleared the Hive
                // box, and the very next login had nothing to fall back on:
                // every activated role silently reverted to buyer. Fetching
                // it from the authoritative table on every emission fixes
                // that regardless of cache state.
                final roles = await _firebaseDataSource.getUserRoles(
                  weAfricaUser.uid,
                );
                final effectiveUser = user.copyWith(activeRoles: roles);

                await _cacheUser(effectiveUser);
                return effectiveUser;
              } catch (e) {
                final cached = await _loadCachedUser();
                if (cached != null) return cached;
                // If Supabase lookup fails, keep Firebase-authenticated user available
                return weAfricaUser;
              }
            })
            .listen((user) {
              if (!_userController!.isClosed) {
                _userController!.add(user);
              }
            });
      },
      onCancel: () {
        _firebaseSubscription?.cancel();
      },
    );

    return _userController!.stream;
  }

  @override
  Future<WeAfricaUser> signInWithEmail(String email, String password) async {
    throw const AuthException(
      message: 'Email sign-in not yet implemented. Use phone verification.',
      code: 'not-implemented',
    );
  }

  @override
  Future<WeAfricaUser> signUpWithEmail(
    String email,
    String password,
    String name,
  ) async {
    throw const AuthException(
      message: 'Email sign-up not yet implemented. Use phone verification.',
      code: 'not-implemented',
    );
  }

  @override
  Future<void> verifyPhoneNumber(String phoneNumber) async {
    await _firebaseDataSource.verifyPhoneNumber(phoneNumber);
  }

  @override
  Future<WeAfricaUser> verifyOTP(String smsCode) async {
    try {
      await _firebaseDataSource.verifyOTP(smsCode);
      final fbUser = _firebaseDataSource.currentUser;
      if (fbUser == null) {
        throw const AuthException(
          message: 'Failed to authenticate. Please try again.',
          code: 'sign-in-failed',
        );
      }
      if (fbUser.phoneNumber != null && fbUser.phoneNumber!.isNotEmpty) {
        await _firebaseDataSource.updateUserProfile(fbUser.uid, {
          'phone_number': fbUser.phoneNumber,
          'updated_at': DateTime.now().toIso8601String(),
        });
      }
      final userDoc = await _firebaseDataSource.getUserDocument(fbUser.uid);
      final user = _firebaseDataSource.mapToUser(userDoc);
      await _cacheUser(user);
      if (_userController != null && !_userController!.isClosed) {
        _userController!.add(user);
      }
      return user;
    } catch (e) {
      throw AuthException(message: _extractMessage(e), code: 'auth-error');
    }
  }

  @override
  Future<WeAfricaUser?> signInWithGoogle() async {
    try {
      await _firebaseDataSource.signInWithGoogle();
      final fbUser = _firebaseDataSource.currentUser;
      if (fbUser == null) return null;

      await _firebaseDataSource.updateUserProfile(fbUser.uid, {
        if (fbUser.email != null) 'email': fbUser.email,

        if (fbUser.displayName != null) 'display_name': fbUser.displayName,

        if (fbUser.photoURL != null) 'photo_url': fbUser.photoURL,

        if (fbUser.phoneNumber != null && fbUser.phoneNumber!.isNotEmpty)
          'phone_number': fbUser.phoneNumber,

        'updated_at': DateTime.now().toIso8601String(),
      });

      final userDoc = await _firebaseDataSource.getUserDocument(fbUser.uid);
      final user = _firebaseDataSource.mapToUser(userDoc);
      await _cacheUser(user);
      return user;
    } catch (e) {
      throw AuthException(
        message: _extractMessage(e),
        code: 'google-auth-error',
      );
    }
  }

  @override
  Future<void> signOut() async {
    await _firebaseDataSource.signOutGoogle();
    await _firebaseDataSource.signOut();
    await _authBox.clear();
  }

  @override
  Future<bool> deleteAccount() async {
    final firebaseUser = _firebaseDataSource.currentUser;
    if (firebaseUser == null) {
      throw const AuthException(
        message: 'You must be logged in to delete your account.',
        code: 'not-authenticated',
      );
    }
    final fullyDeleted = await _firebaseDataSource.deleteAccount(firebaseUser.uid);
    await _firebaseDataSource.signOutGoogle();
    await _firebaseDataSource.signOut();
    await _authBox.clear();
    return fullyDeleted;
  }

  @override
  Future<WeAfricaUser?> getCurrentUser() async {
    final firebaseUser = _firebaseDataSource.currentUser;
    if (firebaseUser == null) return _loadCachedUser();
    try {
      final userDoc = await _firebaseDataSource.getUserDocument(
        firebaseUser.uid,
      );
      return _firebaseDataSource.mapToUser(userDoc);
    } catch (_) {
      return _loadCachedUser();
    }
  }

  @override
  Future<WeAfricaUser> updateProfile({
    String? displayName,
    String? photoUrl,
    String? email,
    String? phoneNumber,
    String? countryCode,
    String? currencyCode,
    String? businessName,
    String? businessDescription,
    String? businessCategory,
    String? businessAddress,
    String? businessWhatsapp,
    String? businessWebsite,
  }) async {
    final firebaseUser = _firebaseDataSource.currentUser;

    if (firebaseUser == null) {
      throw const AuthException(
        message: 'You must be logged in to update your profile.',
        code: 'not-authenticated',
      );
    }

    final updateData = <String, dynamic>{};

    if (displayName != null) updateData['display_name'] = displayName;
    if (photoUrl != null) updateData['photo_url'] = photoUrl;
    if (email != null) updateData['email'] = email;
    if (phoneNumber != null) updateData['phone_number'] = phoneNumber;
    if (countryCode != null) updateData['country_code'] = countryCode;
    if (currencyCode != null) updateData['currency_code'] = currencyCode;

    if (businessName != null) {
      updateData['business_name'] = businessName;
      updateData['is_business'] = true;
    }
    if (businessDescription != null) {
      updateData['business_description'] = businessDescription;
    }
    if (businessCategory != null) {
      updateData['business_category'] = businessCategory;
    }
    if (businessAddress != null) {
      updateData['business_address'] = businessAddress;
    }
    if (businessWhatsapp != null) {
      updateData['business_whatsapp'] = businessWhatsapp;
    }
    if (businessWebsite != null) {
      updateData['business_website'] = businessWebsite;
    }

    await _firebaseDataSource.updateUserProfile(firebaseUser.uid, updateData);

    final userDoc = await _firebaseDataSource.getUserDocument(firebaseUser.uid);

    final user = _firebaseDataSource.mapToUser(userDoc);

    await _cacheUser(user);

    return user;
  }

  @override
  Future<void> updateFcmToken(String token) async {
    final firebaseUser = _firebaseDataSource.currentUser;
    if (firebaseUser == null) return;
    await _firebaseDataSource.updateFcmToken(firebaseUser.uid, token);
  }

  @override
  Future<bool> isPhoneRegistered(String phoneNumber) async {
    return _firebaseDataSource.isPhoneRegistered(phoneNumber);
  }

  @override
  Future<WeAfricaUser> refreshUser() async {
    final firebaseUser = _firebaseDataSource.currentUser;
    if (firebaseUser == null) {
      throw const AuthException(
        message: 'You must be logged in to refresh your profile.',
        code: 'not-authenticated',
      );
    }
    final userDoc = await _firebaseDataSource.getUserDocument(firebaseUser.uid);
    final user = _firebaseDataSource.mapToUser(userDoc);
    await _cacheUser(user);
    if (_userController != null && !_userController!.isClosed) {
      _userController!.add(user);
    }
    return user;
  }

  Future<void> _cacheUser(WeAfricaUser user) async {
    await _authBox.put('currentUser', user.toJson());
  }

  @override
  Future<void> activateRole(
    String role, {
    Map<String, dynamic>? profileData,
  }) async {
    final firebaseUser = _firebaseDataSource.currentUser;
    if (firebaseUser == null) {
      throw const AuthException(
        message: 'Not authenticated',
        code: 'not-authenticated',
      );
    }
    final uid = firebaseUser.uid;
    await _firebaseDataSource.insertUserRole(uid, role);
    if (profileData != null && profileData.isNotEmpty) {
      await _firebaseDataSource.createRoleProfile(uid, role, profileData);
    }
    try {
      final cached = _authBox.get('currentUser');
      if (cached != null && cached is Map) {
        final userData = Map<String, dynamic>.from(cached);
        final activeRoles = List<String>.from(
          userData['activeRoles'] ?? ['buyer'],
        );
        if (!activeRoles.contains(role)) activeRoles.add(role);
        userData['activeRoles'] = activeRoles;
        final roleMapping = <String, String>{
          'seller': 'seller',
          'employer': 'employer',
          'job_seeker': 'job_seeker',
          'service_provider': 'service_provider',
          'driver': 'driver',
          'creator': 'creator',
          'property_agent': 'property_agent',
          'vehicle_dealer': 'vehicle_dealer',
        };
        userData['role'] = roleMapping[role] ?? 'buyer';
        await _authBox.put('currentUser', userData);
        final updatedUser = WeAfricaUser.fromJson(userData);
        if (_userController != null && !_userController!.isClosed) {
          _userController!.add(updatedUser);
        }
      }
    } catch (e) {
      debugPrint('activateRole cache sync failed: $e');
    }
  }

  @override
  Future<bool> hasRole(String role) async {
    final firebaseUser = _firebaseDataSource.currentUser;
    if (firebaseUser == null) return false;
    return _firebaseDataSource.userHasRole(firebaseUser.uid, role);
  }

  @override
  Future<List<String>> getUserRoles() async {
    final firebaseUser = _firebaseDataSource.currentUser;
    if (firebaseUser == null) return ['buyer'];
    return _firebaseDataSource.getUserRoles(firebaseUser.uid);
  }

  @override
  Future<void> requestRoleApproval(String role) async {
    final firebaseUser = _firebaseDataSource.currentUser;
    if (firebaseUser == null) {
      throw const AuthException(
        message: 'Not authenticated',
        code: 'not-authenticated',
      );
    }
    await _firebaseDataSource.insertRoleApproval(firebaseUser.uid, role);
  }

  Future<WeAfricaUser?> _loadCachedUser() async {
    final cached = _authBox.get('currentUser');
    if (cached != null && cached is Map) {
      try {
        return WeAfricaUser.fromJson(Map<String, dynamic>.from(cached));
      } catch (_) {
        return null;
      }
    }
    return null;
  }
}
