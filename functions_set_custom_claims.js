/**
 * Firebase Cloud Functions — custom claims for Supabase Third-Party Auth.
 *
 * WHY THIS EXISTS
 * Supabase's RLS policies read two things off the Firebase ID token:
 *   - role: 'authenticated'   -> without this, Supabase treats every request
 *                                 as the 'anon' role, no matter who's logged in
 *   - admin: true             -> the ONLY thing that grants admin access
 *                                 (see admin_auth_provider.dart / the RLS file)
 * Neither of these can be set by the client. Only this server-side Cloud
 * Function (running with the Admin SDK) can set them, which is what makes
 * them trustworthy for security decisions.
 *
 * SETUP
 *   1. `firebase init functions` in your project root if you haven't already
 *   2. Put this file's contents into functions/index.js (merge with any
 *      existing functions you have)
 *   3. `firebase deploy --only functions`
 *   4. Run the one-time backfill script at the bottom for existing users
 *   5. To promote a specific user to admin, call setAdminClaim (see below)
 *      — do this from a trusted environment (your own machine with the
 *      Admin SDK service account key), never from the app.
 */

const { initializeApp } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { beforeUserCreated } = require('firebase-functions/v2/identity');

initializeApp();

// ── 1. Automatically tag every NEW user with role: 'authenticated' ─────────
// Requires your Firebase project to be on "Identity Platform" (the Blocking
// Functions upgrade) — Firebase Console will prompt you to enable this the
// first time you deploy a beforeUserCreated function; it's free.
exports.setDefaultClaims = beforeUserCreated((event) => {
  return {
    customClaims: {
      role: 'authenticated',
    },
  };
});

// ── 2. Callable function to grant/revoke admin access ───────────────────────
// Restricted to callers who are ALREADY admins, so only an existing admin
// can promote someone else — the very first admin must be set via the
// one-time script below, run directly with the Admin SDK (not through the app).
exports.setAdminClaim = onCall(async (request) => {
  if (!request.auth || request.auth.token.admin !== true) {
    throw new HttpsError('permission-denied', 'Only existing admins can grant admin access.');
  }

  const { targetUid, isAdmin } = request.data;
  if (!targetUid || typeof isAdmin !== 'boolean') {
    throw new HttpsError('invalid-argument', 'targetUid (string) and isAdmin (boolean) are required.');
  }

  const targetUser = await getAuth().getUser(targetUid);
  await getAuth().setCustomUserClaims(targetUid, {
    ...targetUser.customClaims,
    role: 'authenticated', // keep this set too, in case it was ever missing
    admin: isAdmin,
  });

  return { success: true, targetUid, isAdmin };
});

/**
 * ── 3. ONE-TIME SCRIPTS — run these yourself with `node`, using a service
 * account key, NOT as deployed Cloud Functions. These are here as reference
 * for the two manual steps you need to do once:
 *
 * (a) Backfill role: 'authenticated' onto every EXISTING user (the
 *     beforeUserCreated function above only fires for brand-new sign-ups):
 *
 *   const admin = require('firebase-admin');
 *   admin.initializeApp();
 *   async function backfill() {
 *     let nextPageToken;
 *     do {
 *       const result = await admin.auth().listUsers(1000, nextPageToken);
 *       for (const user of result.users) {
 *         await admin.auth().setCustomUserClaims(user.uid, {
 *           ...user.customClaims,
 *           role: 'authenticated',
 *         });
 *       }
 *       nextPageToken = result.pageToken;
 *     } while (nextPageToken);
 *     console.log('Done backfilling role claim.');
 *   }
 *   backfill();
 *
 * (b) Grant your FIRST admin account (after this, that admin can promote
 *     others through the app using the setAdminClaim callable above):
 *
 *   const admin = require('firebase-admin');
 *   admin.initializeApp();
 *   async function makeFirstAdmin(email) {
 *     const user = await admin.auth().getUserByEmail(email);
 *     await admin.auth().setCustomUserClaims(user.uid, {
 *       ...user.customClaims,
 *       role: 'authenticated',
 *       admin: true,
 *     });
 *     console.log(`${email} is now an admin.`);
 *   }
 *   makeFirstAdmin('your-real-admin-email@example.com');
 *
 * IMPORTANT: after granting/revoking admin, that user must sign out and back
 * in (or call getIdTokenResult(true) to force-refresh) before the new claim
 * takes effect — ID tokens are cached for up to an hour otherwise.
 */
