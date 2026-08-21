# Firebase Deployment Guide — Self Evaluator

## What Firebase does in this app

| Feature | Firebase service | Used by |
|---|---|---|
| Authentication | Firebase Auth | User login/signup (all screens) |
| Pool storage | Firestore `feedbackPools` | Engine 3 (create pool, submissions) |
| Dashboard data | Firestore `users` | `_loadUserData()` in dashboard |

> **Supabase handles Engines 1 & 2.** Firebase is only needed for Auth + Engine 3 pools.

---

## Step 1 — Deploy Security Rules

### Via Firebase Console (easiest)
1. Go to [Firebase Console](https://console.firebase.google.com) → project `selfevaluator-001`
2. **Firestore Database → Rules** tab
3. Replace all existing rules with the contents of `firestore.rules` (in this folder)
4. Click **Publish**

### Via Firebase CLI
```bash
# From the project root (where firebase.json is)
firebase deploy --only firestore:rules
```

---

## Step 2 — Deploy Indexes

### Via Firebase Console
1. **Firestore Database → Indexes** tab
2. If the `feedbackPools` composite index doesn't exist:
   - Click **Add Index**
   - Collection: `feedbackPools`
   - Fields: `ownerUserId ASC`, `creationTimestamp DESC`
   - Scope: Collection
3. Repeat for `submissions`: `timestamp DESC`, Collection Group scope

### Via Firebase CLI (faster)
```bash
# From the project root (where firebase.json is)
firebase deploy --only firestore:indexes
```

> **Note:** Indexes take 2–5 minutes to build. The app will show an error link in the console if an index is missing — just click the link to auto-create it.

---

## Step 3 — Verify Authentication is Enabled

1. **Authentication → Sign-in method**
2. Make sure **Email/Password** is enabled
3. Optionally enable **Google** sign-in if you want social login

---

## What the Rules Protect

| Collection | Who can write | Who can read |
|---|---|---|
| `feedbackPools` | Authenticated users (own pools only) | Authenticated pool owner |
| `feedbackPools/{id}/submissions` | **Anyone** (anonymous respondents) | Pool owner only |
| `users` | The authenticated user (own doc) | Same user only |
| `reflections` | Authenticated user (own docs) | Same user only |

### Key design: Engine 3 safety
- Respondents **do not need to be logged in** to submit feedback
- Submissions are **write-only** for respondents — they cannot read back their own submission or anyone else's
- Pool owners can **only read aggregated data** in the Flutter app — raw submissions are fetched but displayed as bar chart averages, never as individual messages

---

## Files in this folder

| File | Action |
|---|---|
| `firestore.rules` | Paste into Firestore Rules tab → Publish |
| `firestore.indexes.json` | Deploy via CLI or manually add indexes |

---

## No changes to `firebase.json` or `google-services.json`

Those are already in the Flutter project and configured. Don't replace them.
