/**
 * WeAfrica Marketplace - Setup Script for Firebase Custom Claims & Supabase RLS
 * 
 * USAGE:
 *   1. Go to Firebase Console → Project Settings → Service Accounts
 *   2. Click "Generate New Private Key" → download as service-account-key.json
 *   3. Place service-account-key.json in this same directory
 *   4. Run: node scripts/setup_auth.js
 *   5. Delete service-account-key.json when done (it's sensitive!)
 *
 * PREREQUISITES:
 *   - npm install firebase-admin
 *   - Your Firebase UID (get it from the app's profile or Firebase Console)
 */

const admin = require('firebase-admin');
const path = require('path');
const fs = require('fs');

const KEY_PATH = path.join(__dirname, 'service-account-key.json');

if (!fs.existsSync(KEY_PATH)) {
  console.error(`
  ❌ service-account-key.json not found!
  
  Steps:
  1. Go to https://console.firebase.google.com/project/marketplace-weafrica/settings/serviceaccounts/adminsdk
  2. Click "Generate New Private Key"
  3. Save the file as: ${KEY_PATH}
  4. Run this script again
  5. Delete the key file when done
  `);
  process.exit(1);
}

const serviceAccount = require(KEY_PATH);

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
});

// ── Parse arguments ──────────────────────────────────────────
const args = process.argv.slice(2);
let adminUid = null;

for (let i = 0; i < args.length; i++) {
  if (args[i] === '--make-admin' && args[i + 1]) {
    adminUid = args[i + 1];
  }
}

async function main() {
  console.log('🔐 WeAfrica Auth Setup\n');

  // Step 1: Backfill role: 'authenticated' on ALL users
  console.log('📋 Step 1: Backfilling "role: authenticated" on all users...');
  let nextPageToken;
  let count = 0;
  do {
    const result = await admin.auth().listUsers(1000, nextPageToken);
    const promises = result.users.map(async (user) => {
      // Preserve existing claims (e.g. admin) and add role
      await admin.auth().setCustomUserClaims(user.uid, {
        ...user.customClaims,
        role: 'authenticated',
      });
      count++;
    });
    await Promise.all(promises);
    nextPageToken = result.pageToken;
    console.log(`   Processed ${count} users...`);
  } while (nextPageToken);
  console.log(`   ✅ Done! ${count} users updated with role: authenticated\n`);

  // Step 2: Make a specific user an admin (optional)
  if (adminUid) {
    console.log(`📋 Step 2: Granting admin access to user: ${adminUid}...`);
    const user = await admin.auth().getUser(adminUid);
    await admin.auth().setCustomUserClaims(adminUid, {
      ...user.customClaims,
      role: 'authenticated',
      admin: true,
    });
    console.log(`   ✅ User ${adminUid} is now an admin!\n`);
  } else {
    console.log('📋 Step 2: Skipped admin grant (pass --make-admin <UID> to set an admin)\n');
  }

  console.log('🎉 Setup complete!');
  console.log('');
  console.log('Next steps:');
  console.log('  1. Users must sign out and sign back in for new claims to take effect');
  console.log('  2. Configure Supabase Third-Party Auth in the dashboard');
  console.log('  3. Run the SQL migration script in Supabase SQL Editor');
  console.log('');
  console.log('⚠️  DELETE service-account-key.json now:');
  console.log(`     rm ${KEY_PATH}`);
}

main().catch((err) => {
  console.error('❌ Error:', err);
  process.exit(1);
});