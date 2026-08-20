# Self Evaluator — Backend Deployment Guide

> **Frontend is complete.** This guide covers deploying the two backend services:
> **HuggingFace Spaces** (FastAPI AI backend) and **Supabase** (database).

---

## Part 1 — Supabase Setup

### Step 1 — Create / open your Supabase project
1. Go to [supabase.com](https://supabase.com) and open your project  
   (`jjnbusmjsgjyjgomhuij.supabase.co`)
2. Click **SQL Editor** in the left sidebar

### Step 2 — Run the schema
1. Open [`supabase/schema.sql`](../supabase/schema.sql)
2. Copy the **entire file contents**
3. Paste into the SQL Editor and click **Run**

That creates:

| Table | Purpose |
|-------|---------|
| `users` | Bot-side user records (keyed by Supabase auth UUID) |
| `journeys` | One per (user, category) — MCQ state + AI summaries |
| `mcq_answers` | Individual MCQ answers inside each journey |
| `chat_history` | Engine 1 conversation log |
| `reminders` | Scheduled follow-up reminders |
| `pools` | Engine 3 secondary write (primary is Firestore) |

### Step 3 — Get your keys
Go to **Project Settings → API**:

| Key | Where to use |
|-----|-------------|
| **Project URL** | Flutter `supabase_url` + HF backend `SUPABASE_URL` secret |
| **anon / public key** | Flutter `supabase_anon_key` |
| **service_role / secret key** | HuggingFace Space secret `SUPABASE_SERVICE_KEY` |

> ⚠️ **Never expose the service_role key in the Flutter app.** It bypasses RLS. Only the HF backend uses it.

### Step 4 — Enable Auth (if not done already)
1. Go to **Authentication → Providers**
2. Enable **Email** provider
3. Optional: enable Google/Apple for social login

---

## Part 2 — HuggingFace Spaces Setup

### Files to upload
Copy these files from your local folder to your HF Space:

```
lib/huggingface/huggingface.co spaces FrnklWrld Me/
├── app.py            ← UPDATED (upload this — replaces app (2).py)
├── db_helper.py      ← unchanged
├── mcqs.json         ← unchanged
├── requirements.txt  ← unchanged
└── Dockerfile        ← unchanged
```

> **Important:** Upload `app.py` as the main file. The old `app (2).py` can be deleted from the Space.

### Step 1 — Open your Space
Go to: [huggingface.co/spaces/FrnklWrld/Me](https://huggingface.co/spaces/FrnklWrld/Me)

### Step 2 — Upload the new app.py
1. Click **Files** tab
2. Click **Upload file**
3. Upload `app.py` from `lib/huggingface/huggingface.co spaces FrnklWrld Me/app.py`
4. If `app (2).py` exists, delete it (the Dockerfile likely points to `app.py` already — check below)

### Step 3 — Check your Dockerfile
Your Dockerfile should have:
```dockerfile
CMD ["uvicorn", "app:app", "--host", "0.0.0.0", "--port", "7860"]
```
If it says `app (2):app` — change it to `app:app`.

### Step 4 — Set Secrets
Go to **Settings → Variables and Secrets** in your Space:

| Secret Name | Value |
|-------------|-------|
| `HF_TOKEN` | Your HuggingFace API token (with Inference access) |
| `SUPABASE_URL` | `https://jjnbusmjsgjyjgomhuij.supabase.co` |
| `SUPABASE_SERVICE_KEY` | Your Supabase service_role key (from Step 3 above) |

### Step 5 — Restart the Space
Click **Factory reset** or push any file change to trigger a rebuild.

### Step 6 — Verify
Visit: `https://frnklnwrld-me.hf.space/health`

Expected response:
```json
{
  "status": "OK",
  "engines": ["Engine 1: Daily Check-in", "Engine 2: MCQ Journey", "Engine 3: Pool (Firestore)"],
  "models": ["Llama-3-8B-Instruct", "Llama-3.1-8B-Instruct", "Llama-3.2-1B-Instruct"],
  "token_configured": true
}
```

Also visit: `https://frnklnwrld-me.hf.space/db-test`

Expected:
```json
{ "status": "connected", "users_count": 0 }
```

---

## Part 3 — Flutter App Keys

In `lib/main.dart` (already set up), the Supabase init block:
```dart
await Supabase.initialize(
  url: 'https://jjnbusmjsgjyjgomhuij.supabase.co',
  anonKey: 'YOUR_ANON_KEY_HERE',  // ← paste your anon key
);
```

The HF backend URL in Flutter screens:
```dart
// lib/screens/self_eval/mcq_session_screen.dart
// lib/screens/chatbot/chatbot_screen.dart
static const _baseUrl = 'https://frnklnwrld-Me.hf.space';
```
These are already correct — no changes needed.

---

## Part 4 — Firestore (Engine 3 Pools)

Engine 3 (Muhasabah Pool) uses **Firebase Firestore** as its primary store.
The Flutter app already has `google-services.json` and Firebase initialized.

Firestore collections used:

| Collection | Purpose |
|-----------|---------|
| `feedbackPools` | Pool metadata (category, share token, question IDs) |
| `feedbackPools/{id}/submissions` | Anonymous responses (no user ID stored) |
| `users` | Legacy — `lastReflectionDate` for dashboard display |

No extra Firestore setup needed — rules and collections are created automatically on first write.

**Optional:** Go to Firebase Console → Firestore → Rules and add:
```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Pool owners can read/write their own pools
    match /feedbackPools/{poolId} {
      allow read, write: if request.auth != null && 
                            resource.data.ownerUserId == request.auth.uid;
      // Anyone with the link can submit anonymously
      match /submissions/{subId} {
        allow create: if true;  // anonymous submission
        allow read: if request.auth != null && 
                       get(/databases/$(database)/documents/feedbackPools/$(poolId))
                       .data.ownerUserId == request.auth.uid;
      }
    }
  }
}
```

---

## Summary Checklist

### Supabase
- [ ] Paste `supabase/schema.sql` into SQL Editor → Run
- [ ] Copy anon key → paste into Flutter `main.dart`
- [ ] Copy service_role key → set as `SUPABASE_SERVICE_KEY` in HF Space secrets

### HuggingFace
- [ ] Upload `app.py` to HF Space (replace old `app (2).py`)
- [ ] Verify Dockerfile CMD points to `app:app`
- [ ] Set `HF_TOKEN`, `SUPABASE_URL`, `SUPABASE_SERVICE_KEY` secrets
- [ ] Visit `/health` — confirm `"status": "OK"`
- [ ] Visit `/db-test` — confirm `"status": "connected"`

### Firebase
- [ ] (Optional) Update Firestore security rules as above
- [ ] `google-services.json` already in project — no action needed

---

## API Reference (for testing)

```bash
# Health check
curl https://frnklnwrld-me.hf.space/health

# Engine 1 — daily check-in chat
curl -X POST https://frnklnwrld-me.hf.space/chat \
  -H "Content-Type: application/json" \
  -d '{"message": "How do I improve patience?", "user_id": "test_user", "category": "General"}'

# Engine 2 — start MCQ journey
curl -X POST https://frnklnwrld-me.hf.space/chat \
  -H "Content-Type: application/json" \
  -d '{"message": "start journey", "user_id": "test_user", "category": "Spiritual Practice"}'

# Engine 2 — submit answers
curl -X POST https://frnklnwrld-me.hf.space/chat \
  -H "Content-Type: application/json" \
  -d '{
    "message": "submitting answers",
    "user_id": "test_user",
    "category": "Spiritual Practice",
    "answers": [
      {"question_num": 1, "answer": "Often",     "score": 4},
      {"question_num": 2, "answer": "Sometimes", "score": 3}
    ]
  }'

# Get journey status (used by summary screen)
curl "https://frnklnwrld-me.hf.space/journey/test_user?category=Spiritual+Practice"
```
