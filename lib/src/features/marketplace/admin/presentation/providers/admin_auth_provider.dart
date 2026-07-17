import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Admin authentication state for the web-only admin panel.
///
/// SECURITY: Admin status is NOT a local boolean toggle. It is derived from
/// a real Firebase sign-in plus a server-set `admin: true` custom claim on
/// that user's ID token. The claim is set by a Firebase Cloud Function using
/// the Admin SDK — it can never be set by the client, so a user cannot grant
/// themselves admin access no matter what they do in the app.
///
/// This state is also just a *UI convenience* for routing. The real
/// enforcement happens at the database via Row Level Security policies that
/// check the same `admin` claim — so even if someone bypassed this screen
/// entirely and called the database directly, they'd still be rejected.
final adminAuthenticatedProvider = StateProvider<bool>((ref) => false);

final adminAuthErrorProvider = StateProvider<String?>((ref) => null);

class AdminAuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Signs in with email/password, then verifies the `admin` custom claim
  /// on the resulting ID token. Returns true only if both succeed.
  ///
  /// Throws a user-facing message string on failure (wrong password, not an
  /// admin account, etc.) rather than raw Firebase exceptions.
  Future<bool> signIn({required String email, required String password}) async {
    UserCredential credential;
    try {
      credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          throw 'Invalid admin credentials. Access denied.';
        case 'too-many-requests':
          throw 'Too many failed attempts. Try again later.';
        default:
          throw 'Sign-in failed: ${e.message ?? e.code}';
      }
    }

    // Force-refresh so we get the latest custom claims, not a cached token
    // from before this account was granted (or revoked) admin access.
    final tokenResult = await credential.user!.getIdTokenResult(true);
    final isAdmin = tokenResult.claims?['admin'] == true;

    if (!isAdmin) {
      await _auth.signOut();
      throw 'This account does not have admin access.';
    }

    return true;
  }

  Future<void> signOut() => _auth.signOut();

  /// Re-checks admin status for an already-signed-in user (e.g. on app
  /// restart), without prompting for credentials again.
  Future<bool> checkCurrentUserIsAdmin() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    final tokenResult = await user.getIdTokenResult(true);
    return tokenResult.claims?['admin'] == true;
  }
}

final adminAuthServiceProvider = Provider<AdminAuthService>((ref) => AdminAuthService());
