# Supabase Deployment Guide — Self Evaluator

## What lives in Supabase

| Engine | Tables used | Who writes |
|---|---|---|
| Engine 1 (Chatbot) | `users`, `chat_history` | HuggingFace backend |
| Engine 2 (MCQ Journey) | `users`, `journeys`, `mcq_answers` | HuggingFace backend |
| Engine 3 (Muhasabah Pool) | `pools` (copy only) | Flutter app (non-fatal fallback) |

> The **primary store for Engine 3** is Firebase Firestore (`feedbackPools` collection).  
> Supabase receives a secondary copy of pool metadata for future analytics.

---

## Step 1 — Run the Schema

1. Open [Supabase Dashboard](https://supabase.com/dashboard) → your project
2. Go to **SQL Editor** (left sidebar)
3. Click **New Query**
4. Copy the full contents of `schema.sql` (same folder as this README)
5. Click **Run**

You should see `Success. No rows returned` — that means all tables, indexes, views and RLS policies are created.

> **Already have some tables?** All `CREATE TABLE` statements use `IF NOT EXISTS` — they will be safely skipped. Only new tables will be added.

---

## Step 2 — Get Your Keys

Go to **Project Settings → API**:

| Key | Where to use |
|---|---|
| **Project URL** | Already in `db_helper.py` as `SUPABASE_URL` |
| **anon / public key** | Already in Flutter `lib/supabase_config.dart` |
| **service_role key** | Add to HuggingFace Space secrets (see HF guide) |

> ⚠️ **Never commit the `service_role` key to git.** It bypasses all RLS.

---

## Step 3 — Enable Realtime (for journeys_screen live updates)

1. Go to **Database → Replication**
2. Find the `journeys` table → toggle **Realtime** ON
3. Do the same for `chat_history` if you want live chat sync

---

## Step 4 — Verify

Run these quick checks in SQL Editor:

```sql
-- Check all tables exist
SELECT table_name FROM information_schema.tables
WHERE table_schema = 'public'
ORDER BY table_name;

-- Should return: chat_history, journeys, mcq_answers, pools, reminders, users

-- Check views exist
SELECT table_name FROM information_schema.views
WHERE table_schema = 'public';

-- Should return: upcoming_reminders, user_summary
```

---

## Table Reference

### `users`
| Column | Type | Notes |
|---|---|---|
| `id` | UUID | Primary key |
| `display_name` | TEXT UNIQUE | Used as the user identifier in HF backend |
| `email` | TEXT | Optional |
| `last_seen` | TIMESTAMPTZ | Updated on every `/chat` call |
| `total_interactions` | INT | Incremented by HF backend |

### `journeys`
| Column | Type | Notes |
|---|---|---|
| `user_id` | TEXT | Links to `users.display_name` |
| `category` | TEXT | Matches Engine 2 category names |
| `pending_questions` | JSONB | MCQ batch not yet answered |
| `cumulative_summary` | JSONB | `{overall_avg, progress_note, last_updated}` |
| `main_loopholes` | TEXT[] | Low-scoring question labels |
| `is_completed` | BOOLEAN | Set true when session completes |

### `mcq_answers`
| Column | Type | Notes |
|---|---|---|
| `journey_id` | UUID FK | Links to `journeys.id` |
| `score` | INT (1–5) | Maps to Never=1 … Always=5 |
| `batch_number` | BIGINT | Unix timestamp — groups a session's answers |

### `pools`
| Column | Type | Notes |
|---|---|---|
| `owner_id` | TEXT | Supabase or Firebase UID |
| `share_token` | TEXT UNIQUE | 10-char base64 URL token |
| `min_threshold` | INT | Default 5 — responses before results unlock |

---

## No changes needed to existing Flutter code

The Flutter app already connects to Supabase. The only new thing is the `pools` table (secondary write). The app handles failure silently if the table doesn't exist yet.
