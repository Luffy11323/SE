# Self Evaluator — Backend Deployment Master Guide

Three services power the app. Each has its own subfolder with a README and copy-paste files.

---

## Folder Structure

```
deploy/
├── huggingface/          ← Engine 1 & 2 AI backend (FastAPI on HF Spaces)
│   ├── README.md         ← Start here for HF deployment
│   └── db_helper.py      ← REPLACE this file in your HF Space
│
├── firebase/             ← Engine 3 pool storage + Auth
│   ├── README.md         ← Start here for Firebase deployment
│   ├── firestore.rules   ← PASTE into Firestore Rules tab
│   └── firestore.indexes.json ← Deploy via CLI or add manually
│
└── supabase/             ← Engine 1 & 2 data persistence
    ├── README.md         ← Start here for Supabase deployment
    └── schema.sql        ← PASTE into Supabase SQL Editor and Run
```

---

## Which engine uses what

```
Engine 1 — Daily Check-In (Chatbot)
  Flutter → POST /chat (HuggingFace) → writes to Supabase (users, chat_history)

Engine 2 — MCQ Life Journey
  Flutter → POST /chat "start journey" (HuggingFace) → writes to Supabase (journeys, mcq_answers)
  Flutter reads journeys table via Supabase Realtime (JourneysScreen)

Engine 3 — Muhasabah Pool
  Flutter → writes to Firestore feedbackPools (primary)
  Flutter → writes to Supabase pools table (secondary, non-fatal if missing)
  Anonymous respondents → write to Firestore feedbackPools/{id}/submissions
  Pool owner reads → aggregated bar chart from Firestore (no raw messages shown)
```

---

## Deployment order (do this sequence)

1. **Supabase first** — run `schema.sql` so the HF backend can connect
2. **HuggingFace second** — upload `db_helper.py`, set secrets (`HF_TOKEN`, `SUPABASE_SERVICE_KEY`)
3. **Firebase last** — publish `firestore.rules`, deploy indexes

Each step is fully independent. The app will work partially without any one of them  
(e.g., missing Firebase = Engine 3 pools fail silently; missing Supabase = HF backend errors).

---

## Secrets reference

| Secret | Where it lives | What it unlocks |
|---|---|---|
| `HF_TOKEN` | HF Space → Settings → Secrets | LLM API calls (Engines 1 & 2) |
| `SUPABASE_SERVICE_KEY` | HF Space → Settings → Secrets | Backend writes to all Supabase tables |
| Supabase `anon` key | Flutter `lib/supabase_config.dart` | Flutter reads journeys table (Realtime) |
| `google-services.json` | `android/app/` | Firebase Auth + Firestore in Flutter |

> **Never commit `SUPABASE_SERVICE_KEY` or `HF_TOKEN` to git.**  
> Both are set as HF Space secrets, not in code.

---

## Already working (don't touch)

- `app (2).py` in the HF Space — backend is live and handling requests
- `google-services.json` — Firebase already configured in the Flutter app
- `lib/firebase_options.dart` — auto-generated, don't modify
- Supabase `anon` key in Flutter — already set in `lib/supabase_config.dart`
