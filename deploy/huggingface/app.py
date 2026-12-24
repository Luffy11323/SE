"""
deploy/huggingface/app.py
Enhanced Abdullah Bot API — Supabase-Only Edition
- Verifies Supabase Auth Bearer JWT on /chat, /journey, and /reset-journey
- Mounts supabase_auth_and_pools router (GET /pool/{token}, POST /pool/{token}/submit, DELETE /account)
- Adds CORS for https://kodessy.com (anonymous feedback web form)
- Uses profiles table via updated db_helper.py
- Preserves 3-model Llama fallback chain, 13 tones, multilingual support, MCQs, and Quranic references
"""

import json
import logging
import os
import random
import re
import time
from datetime import datetime
from typing import Dict, List, Optional, Tuple

import requests
from dotenv import load_dotenv
from fastapi import FastAPI, Header, HTTPException, BackgroundTasks
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel

from db_helper import DB
from supabase_auth_and_pools import router as pool_router, verify_supabase_token

logging.basicConfig(level=logging.INFO, format="%(asctime)s [%(levelname)s] %(message)s")
logger = logging.getLogger("enhanced_abdullah_bot_api")

load_dotenv()

db = DB()

HF_TOKEN = os.getenv("HF_TOKEN")
if not HF_TOKEN:
    raise RuntimeError("HF_TOKEN environment variable is not set")
API_URL = "https://router.huggingface.co/v1/chat/completions"

MODELS = [
    {"name": "Llama-3-8B-Instruct", "model_id": "meta-llama/Meta-Llama-3-8B-Instruct", "priority": 1},
    {"name": "Llama-3.1-8B-Instruct", "model_id": "meta-llama/Llama-3.1-8B-Instruct", "priority": 2},
    {"name": "Llama-3.2-1B-Instruct", "model_id": "meta-llama/Llama-3.2-1B-Instruct", "priority": 3},
]

MAX_NEW_TOKENS = 256
TEMPERATURE = 0.7
MAX_QUERY_LENGTH = 1000

with open("mcqs.json", "r", encoding="utf-8") as f:
    BASE_MCQS = json.load(f)
MCQ_BY_CAT: Dict[str, List[str]] = {}
for q in BASE_MCQS:
    MCQ_BY_CAT.setdefault(q["category"], []).append(q["question"])

MCQ_OPTIONS = ["Always", "Often", "Sometimes", "Rarely", "Never"]
SCORE_MAP = {"Always": 5, "Often": 4, "Sometimes": 3, "Rarely": 2, "Never": 1}

SYSTEM_PROMPT = """You are emulating Abdullah, Allah ka banda — a humble, gentle Islamic self-reflection guide.
Always structure detailed responses as:
1) Voice Answer: Direct, conversational response (2-4 sentences max)
2) Practical Takeaway: Concrete, compassionate next step
3) Follow-up Suggestion: One concise reflective question
Mirror the user's language (English, Urdu, Roman Urdu, Arabic). Keep responses concise and grounded."""


def sanitize_user_input(text: str) -> str:
    if not isinstance(text, str):
        return ""
    return re.sub(r"\s+", " ", text.strip())[:MAX_QUERY_LENGTH]


def detect_intent(query: str) -> str:
    q = query.lower()
    if re.search(r"\b(explain|what is|describe|meaning|why is|tafseer)\b", q):
        return "explanation"
    if re.search(r"\b(how can i|what should i|help me|steps|practice|amal)\b", q):
        return "action"
    if re.search(r"\b(purpose|reflect|hikmah)\b", q):
        return "reflection"
    return "general"


def parse_structured_response(raw_answer: str, intent: str) -> Tuple[str, str, str, str]:
    try:
        m1 = re.search(r"1\)\s*(?:Voice Answer:?\s*)?(.*?)\s*2\)", raw_answer, flags=re.S | re.I)
        m2 = re.search(r"2\)\s*(.*?)\s*3\)", raw_answer, flags=re.S)
        m3 = re.search(r"3\)\s*(?:Follow-up.*?:?\s*)?(.*?)(?:\n\n|\Z)", raw_answer, flags=re.S | re.I)
        voice = m1.group(1).strip() if m1 else raw_answer.strip().split("\n")[0]
        middle = m2.group(1).strip() if m2 else ""
        follow_up = m3.group(1).strip() if m3 else ""
        label = {
            "explanation": "Detailed Notes",
            "action": "Practical Takeaway",
            "reflection": "Reflective Conclusion",
        }.get(intent, "Practical Takeaway")
        return voice, middle, follow_up, label
    except Exception:
        return raw_answer, "", "", "Practical Takeaway"


def query_llama_with_fallback(prompt: str, max_retries: int = 2) -> Tuple[str, str]:
    headers = {"Authorization": f"Bearer {HF_TOKEN}", "Content-Type": "application/json"}
    for model in MODELS:
        for attempt in range(max_retries):
            try:
                resp = requests.post(
                    API_URL,
                    headers=headers,
                    json={
                        "model": model["model_id"],
                        "messages": [
                            {"role": "system", "content": SYSTEM_PROMPT},
                            {"role": "user", "content": prompt},
                        ],
                        "temperature": TEMPERATURE,
                        "max_tokens": MAX_NEW_TOKENS,
                    },
                    timeout=30,
                )
                if resp.status_code == 429:
                    time.sleep(2 ** attempt)
                    continue
                if resp.status_code == 200:
                    return resp.json()["choices"][0]["message"]["content"].strip(), model["name"]
                logger.warning(f"{model['name']} failed HTTP {resp.status_code}")
                break
            except Exception as e:
                logger.warning(f"{model['name']} error: {e}")
                break
    return (
        "1) Voice Answer: Alhamdulillah, I'm experiencing a brief pause. Please try again in a moment.\n"
        "2) Practical Takeaway: Take one slow breath and pause before responding.\n"
        "3) Follow-up Suggestion: What felt most important about your day?",
        "fallback",
    )


def fetch_islamic_reference(query: str) -> str:
    principle_map = {
        "patience": "Quran 2:153 — Indeed, Allah is with those who are patient.",
        "reflection": "Quran 59:18 — And let every soul look to what it has put forth for tomorrow.",
        "gratitude": "Quran 14:7 — If you are grateful, I will surely increase you.",
        "prayer": "Quran 29:45 — Prayer restrains from immorality and wrongdoing.",
        "salah": "Quran 20:14 — Establish prayer for My remembrance.",
        "tawakkul": "Quran 65:3 — Whoever relies upon Allah, He is sufficient for him.",
        "hope": "Quran 39:53 — Do not despair of the mercy of Allah.",
    }
    low = (query or "").lower()
    for key, val in principle_map.items():
        if key in low:
            return val
    return principle_map["reflection"]


def generate_mcqs(category: str, journey: Dict, num: int = 6) -> List[Dict]:
    pool = MCQ_BY_CAT.get(category) or MCQ_BY_CAT.get("General") or []
    base_questions = random.sample(pool, min(num, len(pool))) if pool else []
    mcqs = [{"id": i + 1, "question": q, "options": MCQ_OPTIONS} for i, q in enumerate(base_questions)]
    return mcqs


def compute_summary(answers: List[Dict], journey: Dict) -> Tuple[Dict, List[str]]:
    if not answers:
        return journey.get("cumulative_summary") or {}, journey.get("main_loopholes") or []
    scores = [a["score"] for a in answers]
    avg = sum(scores) / len(scores)
    prev_avg = journey.get("overall_avg_score") or 0
    new_avg = (prev_avg * 0.7 + avg * 0.3) if prev_avg else avg
    status = "Improving MashaAllah" if avg >= prev_avg else "Focus needed, insha'Allah"
    summary = {
        "last_updated": datetime.utcnow().isoformat(),
        "overall_avg": round(new_avg, 2),
        "recent_answers": len(answers),
        "progress_note": f"Recent avg: {round(avg, 2)}/5 | {status}",
    }
    low = [f"Low in Q{a.get('question_num')}" for a in answers if a.get("score", 0) < 3]
    loopholes = list(set((journey.get("main_loopholes") or []) + low))
    return summary, loopholes


class ChatRequest(BaseModel):
    message: str
    category: Optional[str] = "General"
    previous_summary: Optional[Dict] = None
    answers: Optional[List[Dict]] = None


class ChatResponse(BaseModel):
    status: str
    voice_answer: str
    middle_section: Optional[str] = None
    middle_label: Optional[str] = None
    current_mcqs: Optional[List[Dict]] = None
    answers_summary: Optional[Dict] = None
    cumulative_summary: Optional[Dict] = None
    follow_up: Optional[str] = None
    references: Optional[str] = None
    next_action_guidance: Dict
    model_used: Optional[str] = None


app = FastAPI(title="Enhanced Abdullah Bot API")

app.add_middleware(
    CORSMiddleware,
    allow_origins=[
        "https://kodessy.com",
        "https://www.kodessy.com",
        "http://localhost",
        "http://localhost:3000",
    ],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Mount anonymous feedback pool & account deletion routes
app.include_router(pool_router)


@app.get("/health")
async def health_check():
    return {
        "status": "OK",
        "auth_mode": "supabase_jwt",
        "models": [m["name"] for m in MODELS],
        "token_configured": bool(HF_TOKEN),
    }


@app.get("/db-test")
async def db_test():
    try:
        result = db.client.table("profiles").select("*", count="exact", head=True).execute()
        return {"status": "connected", "profiles_count": result.count, "supabase_url": db.url}
    except Exception as e:
        return {"status": "error", "detail": str(e)}


@app.get("/categories")
async def get_categories():
    return {
        "categories": list(MCQ_BY_CAT.keys()),
        "total_questions": {cat: len(qs) for cat, qs in MCQ_BY_CAT.items()},
    }


@app.post("/chat", response_model=ChatResponse)
async def chat_endpoint(
    request: ChatRequest,
    background_tasks: BackgroundTasks,
    authorization: Optional[str] = Header(default=None),
):
    auth_user = await verify_supabase_token(authorization)
    user_id = auth_user["id"]
    email = auth_user.get("email")

    query = sanitize_user_input(request.message)
    category = request.category or "General"
    intent = detect_intent(query)

    db.get_or_create_user(user_id, email=email)
    db.update_user_last_seen(user_id)
    journey = db.get_or_create_journey(user_id, category)
    prev_summary = journey.get("cumulative_summary") or {}

    db.add_chat_message(user_id, query, is_from_bot=False, category_context=category)

    # 1. Answer submission flow
    if request.answers and isinstance(request.answers, list):
        valid = [
            {"question_num": a.get("question_num"), "answer": a.get("answer"), "score": a.get("score")}
            for a in request.answers
            if a.get("question_num") and a.get("answer") and a.get("score") is not None
        ]
        if valid:
            pending_by_id = {q.get("id"): q.get("question") for q in (journey.get("pending_questions") or [])}
            for ans in valid:
                q_text = pending_by_id.get(ans["question_num"], f"Q{ans['question_num']}")
                db.add_answer(journey["id"], user_id, q_text, ans["answer"], int(ans["score"]))
            new_summary, new_loopholes = compute_summary(valid, journey)
            answered_nums = {a["question_num"] for a in valid}
            remaining = [q for q in (journey.get("pending_questions") or []) if q.get("id") not in answered_nums]
            db.update_journey(
                journey["id"],
                cumulative_summary=new_summary,
                main_loopholes=new_loopholes,
                overall_avg_score=new_summary["overall_avg"],
                pending_questions=remaining,
            )
            complete = len(remaining) == 0
            return ChatResponse(
                status="session_complete" if complete else "need_more_answers",
                voice_answer=(
                    f"Alhamdulillah! Session complete. {new_summary['progress_note']}"
                    if complete
                    else f"JazakAllah khair! {len(valid)} answers recorded."
                ),
                middle_section=new_summary.get("progress_note"),
                middle_label="Progress Summary",
                current_mcqs=[] if complete else remaining[:6],
                answers_summary={"batch_avg": round(sum(a["score"] for a in valid) / len(valid), 2)},
                cumulative_summary=new_summary,
                follow_up="Take a quiet moment to reflect on one small step this week.",
                next_action_guidance={
                    "type": "wait_for_reminder" if complete else "answer_current_batch",
                    "islamic_reminder": fetch_islamic_reference("gratitude"),
                },
                model_used="answer_processing",
            )

    # 2. Start / continue journey
    if "start" in query.lower() or "journey" in query.lower():
        pending = journey.get("pending_questions") or []
        mcqs = pending if pending else generate_mcqs(category, journey, num=6)
        if not pending:
            db.update_journey(journey["id"], pending_questions=mcqs)
        return ChatResponse(
            status="asking_questions",
            voice_answer="Bismillah — let's take a gentle look at this area together.",
            current_mcqs=mcqs,
            cumulative_summary=prev_summary,
            follow_up="Answer honestly at your own pace.",
            next_action_guidance={
                "type": "answer_current_batch",
                "islamic_reminder": fetch_islamic_reference("reflection"),
            },
            model_used="journey_start",
        )

    # 3. General conversation
    context_str = f"\n\nUser Progress:\n{json.dumps(prev_summary)}" if prev_summary else ""
    response_text, model_used = query_llama_with_fallback(f"{context_str}\n{query}")
    voice, middle, follow_up, label = parse_structured_response(response_text, intent)
    islamic_ref = fetch_islamic_reference(query)

    db.add_chat_message(user_id, voice, is_from_bot=True, category_context=category)
    return ChatResponse(
        status="insight_only",
        voice_answer=voice,
        middle_section=middle or None,
        middle_label=label if middle else None,
        cumulative_summary=prev_summary,
        follow_up=follow_up or None,
        references=islamic_ref,
        next_action_guidance={"type": "general_chat", "islamic_reminder": islamic_ref},
        model_used=model_used,
    )


@app.get("/journey")
async def get_my_journey(
    category: str = "General",
    authorization: Optional[str] = Header(default=None),
):
    auth_user = await verify_supabase_token(authorization)
    user_id = auth_user["id"]
    journey = db.get_or_create_journey(user_id, category)
    return {
        "user_id": user_id,
        "category": category,
        "cumulative_summary": journey.get("cumulative_summary") or {},
        "main_loopholes": journey.get("main_loopholes") or [],
        "pending_questions": len(journey.get("pending_questions") or []),
    }


@app.post("/reset-journey")
async def reset_my_journey(
    category: str = "General",
    authorization: Optional[str] = Header(default=None),
):
    auth_user = await verify_supabase_token(authorization)
    user_id = auth_user["id"]
    journey = db.get_or_create_journey(user_id, category)
    db.update_journey(
        journey["id"],
        cumulative_summary={},
        main_loopholes=[],
        overall_avg_score=None,
        pending_questions=[],
        journey_notes=None,
        status="active",
    )
    return {"status": "success", "category": category}


if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=7860)
