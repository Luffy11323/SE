# HuggingFace Space — Deployment Guide
# Self Evaluator · Abdullah Bot API

## What's in this folder

| File | Status | Action |
|---|---|---|
| `app.py` | ✅ Already deployed & working | Replace with updated version if shown below |
| `db_helper.py` | ✅ Already deployed & working | Replace with updated version below |
| `requirements.txt` | ✅ Already deployed & working | No changes needed |
| `mcqs.json` | ✅ Already deployed & working | No changes needed |
| `Dockerfile` | ✅ Already deployed & working | No changes needed |

---

## Step 1 — Upload Files

Go to your HuggingFace Space:  
`https://huggingface.co/spaces/FrnklWrld/Me`

Click **Files** → drag and drop each file, OR use the Git method:

```bash
git clone https://huggingface.co/spaces/FrnklWrld/Me
# Copy files from this folder into the cloned repo
git add .
git commit -m "update backend"
git push
```

---

## Step 2 — Set Secrets (Environment Variables)

In your HF Space → **Settings → Variables and Secrets**:

| Secret Name | Value | Notes |
|---|---|---|
| `HF_TOKEN` | Your HuggingFace token | Generate at huggingface.co/settings/tokens |
| `SUPABASE_SERVICE_KEY` | Your Supabase service_role key | From Supabase → Project Settings → API |

> The `SUPABASE_URL` is hardcoded in `db_helper.py` — update it there if your project URL changes.

---

## Step 3 — Verify the Space is Running

Hit these endpoints after deployment:

```
GET  https://frnklnwrld-me.hf.space/health
GET  https://frnklnwrld-me.hf.space/db-test
GET  https://frnklnwrld-me.hf.space/categories
```

All should return `200 OK`.

---

## API Reference (what the Flutter app calls)

### Engine 1 — Daily Check-In (Chatbot)
```
POST /chat
{
  "message": "How are you feeling today?",
  "user_id": "firebase-uid-or-display-name",
  "category": "General"
}
```

### Engine 2 — Start MCQ Journey
```
POST /chat
{
  "message": "start journey",
  "user_id": "...",
  "category": "Spiritual Practice"
}
→ Returns: { status: "asking_questions", current_mcqs: [...] }
```

### Engine 2 — Submit MCQ Answers
```
POST /chat
{
  "message": "submitting answers",
  "user_id": "...",
  "category": "Spiritual Practice",
  "answers": [
    { "question_num": 1, "answer": "Always", "score": 5 },
    { "question_num": 2, "answer": "Sometimes", "score": 3 }
  ]
}
→ Returns: { status: "session_complete" | "need_more_answers", current_mcqs: [...] }
```

### Journey Status
```
GET /journey/{user_id}?category=Spiritual+Practice
→ Returns cumulative_summary, main_loopholes, pending_questions count
```

### Reset Journey
```
POST /reset-journey/{user_id}?category=Spiritual+Practice
```

---

## Files to Upload (copy-paste ready)

**Only upload `db_helper.py` if you see errors in the Space logs.**  
`app.py` (`app (2).py` in your local folder) is the main backend — only replace it if you made changes.

> See `db_helper.py` in this same folder for the updated version with the `pools` table support and a `get_user_messages` fix.
