const { initializeApp } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { beforeUserCreated } = require('firebase-functions/v2/identity');

initializeApp();

exports.setDefaultClaims = beforeUserCreated((event) => {
  return {
    customClaims: {
      role: 'authenticated',
    },
  };
});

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
    role: 'authenticated',
    admin: isAdmin,
  });

  return { success: true, targetUid, isAdmin };
});
