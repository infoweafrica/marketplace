# WeAfrica Marketplace — Fix Posting Issues: Step-by-Step Guide

## Problem
Products and Jobs are not posting because:
1. **Firebase users lack `role: 'authenticated'` custom claim** — Supabase RLS policies check this
2. **Missing database columns** — `condition` on products, `image_urls` on job_posts  
3. **`is_valid_project_jwt()` has placeholder values** — needs real project IDs
4. **Firebase Third-Party Auth may not be configured** in Supabase Dashboard

---

## Step 1: Run SQL Fix in Supabase Dashboard

1. Go to https://app.supabase.com
2. Select project: **lboozifkhxuknllmnqhp**
3. Go to **SQL Editor**
4. Open the file: `scripts/fix_migrations.sql` (in this project)
5. Click **Run**

This will:
- Add missing `condition` column to products table ✅
- Add missing `image_urls` column to job_posts ✅  
- Add missing `moderation_status` column to products ✅
- Fix `is_valid_project_jwt()` with correct project values ✅
- Create permissive RLS policies so posting works immediately ✅

---

## Step 2: Backfill Firebase Users with Custom Claims

The Cloud Functions (`functions/index.js`) would do this automatically on deploy, but your project is on the free Spark plan which doesn't support Cloud Functions.

### Alternative: Run the setup script locally

1. **Download your Firebase service account key:**
   - Go to https://console.firebase.google.com/project/marketplace-weafrica/settings/serviceaccounts/adminsdk
   - Click **"Generate New Private Key"**
   - Download the file

2. **Place the key in the `scripts/` folder:**
   ```bash
   # Move the downloaded file to the right place
   mv ~/Downloads/marketplace-weafrica-firebase-adminsdk-*.json scripts/service-account-key.json
   ```

3. **Run the setup script:**
   ```bash
   cd scripts
   npm install firebase-admin
   node setup_auth.js --make-admin YOUR_FIREBASE_UID
   ```
   Replace `YOUR_FIREBASE_UID` with your actual Firebase UID.

4. **Delete the key file (CRITICAL!):**
   ```bash
   rm service-account-key.json
   ```

### What the script does:
- ✅ Adds `role: 'authenticated'` claim to ALL existing users (backfill)
- ✅ Grants admin access to the specified user
- ✅ Preserves any existing custom claims

---

## Step 3: Configure Supabase Third-Party Auth

1. Go to **Supabase Dashboard** → **Authentication** → **Third-Party Auth**
2. Click **"Add Integration"** → select **Firebase**
3. Use these values:
   - **Firebase Project ID**: `marketplace-weafrica`
   - **Client ID**: (leave blank / default)
4. Complete the setup wizard

---

## Step 4: Users Must Sign Out and Back In

After backfilling custom claims, every user needs to:
1. Sign out of the app
2. Sign back in

This generates a new ID token with the `role: 'authenticated'` claim, which will pass the RLS policies.

---

## Step 5: Test Posting

1. Open the app
2. Sign in
3. Try posting a product or job
4. You should see clear error messages now thanks to the improved error handling

---

## Verification

After completing all steps, run this in Supabase SQL Editor to verify:

```sql
-- Check columns exist
SELECT column_name FROM information_schema.columns 
WHERE table_schema = 'public' AND table_name = 'products' 
  AND column_name IN ('condition', 'moderation_status');

SELECT column_name FROM information_schema.columns 
WHERE table_schema = 'public' AND table_name = 'job_posts' 
  AND column_name = 'image_urls';

-- Check RLS policies
SELECT policyname, permissive, cmd FROM pg_policies 
WHERE tablename IN ('products', 'job_posts') AND cmd = 'INSERT';
```

---

## Troubleshooting

| Symptom | Fix |
|---------|-----|
| "Permission denied. RLS policy rejected insert" | Complete Step 2 + Step 3 + Step 4 |
| "Database setup incomplete. Missing field" | Run `scripts/fix_migrations.sql` (Step 1) |
| "Authentication error" | Complete Step 3 (Third-Party Auth config) |
| "Upload failed" with raw Supabase error | Check browser/device console for actual error |

## Code Changes Already Applied

The following code improvements are already in place:
- `lib/src/core/network/supabase_database_datasource.dart` — Clear error messages for RLS, missing columns, network errors
- `lib/src/features/marketplace/seller/presentation/providers/seller_product_provider.dart` — Shows specific error messages  
- `lib/src/features/marketplace/jobs/presentation/screens/post_job_screen.dart` — Shows specific error messages
- `lib/src/features/marketplace/seller/presentation/screens/quick_sell_screen.dart` — Shows specific error messages