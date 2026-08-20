"""
app.py — Abdullah Bot API (Production Clean)
Engine 1: Daily Situational Check-in (chat/tone/intent)
Engine 2: Life Category MCQ Deep-Dive (start/submit journey)
Engine 3: Muhasabah Pool — handled by Firestore in Flutter; this API is not involved.

Deploy to HuggingFace Spaces as a FastAPI app.
Required Secrets: HF_TOKEN, SUPABASE_URL, SUPABASE_SERVICE_KEY
Required files: db_helper.py, mcqs.json, requirements.txt, Dockerfile
"""

import os
import logging
import re
from typing import Dict, List, Optional, Tuple, Any
from fastapi import FastAPI, HTTPException, BackgroundTasks
from fastapi.responses import HTMLResponse
from pydantic import BaseModel
from datetime import datetime
import random
import json
import requests
import time
from db_helper import DB
from dotenv import load_dotenv

logging.basicConfig(level=logging.INFO, format="%(asctime)s [%(levelname)s] %(message)s")
logger = logging.getLogger("abdullah_bot_api")

load_dotenv()
db = DB()

# ── HuggingFace Router Config ─────────────────────────────────────────────────
HF_TOKEN = os.getenv("HF_TOKEN")
if not HF_TOKEN:
    raise RuntimeError("HF_TOKEN environment variable is not set")

API_URL = "https://router.huggingface.co/v1/chat/completions"

MODELS = [
    {"name": "Llama-3-8B-Instruct",    "model_id": "meta-llama/Meta-Llama-3-8B-Instruct",  "priority": 1},
    {"name": "Llama-3.1-8B-Instruct",  "model_id": "meta-llama/Llama-3.1-8B-Instruct",     "priority": 2},
    {"name": "Llama-3.2-1B-Instruct",  "model_id": "meta-llama/Llama-3.2-1B-Instruct",     "priority": 3},
]

MAX_NEW_TOKENS   = 256
TEMPERATURE      = 0.7
MAX_QUERY_LENGTH = 1000

# ── MCQ Data ──────────────────────────────────────────────────────────────────
with open("mcqs.json", "r") as f:
    BASE_MCQS = json.load(f)

MCQ_BY_CAT: Dict[str, List[str]] = {}
for q in BASE_MCQS:
    MCQ_BY_CAT.setdefault(q["category"], []).append(q["question"])

MCQ_OPTIONS = ["Always", "Often", "Sometimes", "Rarely", "Never"]
SCORE_MAP   = {"Always": 5, "Often": 4, "Sometimes": 3, "Rarely": 2, "Never": 1}

# ── Tone / Language / Persona ─────────────────────────────────────────────────
TONE_KEYWORDS = {
    "sad":       ["sad", "depressed", "down", "unhappy", "sorrow", "lonely", "pain", "hurt",
                  "dukhi", "افسردہ", "غمگین", "پریشان", "udasi", "اداسی", "حزين", "محزون"],
    "confused":  ["confused", "dont know", "what now", "uncertain", "lost", "perplexed",
                  "uljhan", "الجھن", "samajh nahi", "سمجھ نہیں"],
    "energetic": ["excited", "hyped", "lets go", "pump", "energetic", "josh", "جوش"],
    "dive_deep": ["explain in detail", "deep", "dive", "analyze", "break down", "detail",
                  "tafseel", "تفصیل", "تفصیلی", "explain step", "تفصیل سے"],
    "angry":     ["angry", "mad", "furious", "pissed", "upset", "ghussa", "غصہ"],
    "curious":   ["wonder", "curious", "why is", "what is", "how come", "kyun", "کیوں"],
    "anxious":   ["anxious", "stressed", "worried", "nervous", "paranoid", "fikar", "فکر", "پریشان"],
    "grateful":  ["thankful", "grateful", "appreciate", "shukriya", "شکریہ",
                  "alhamdulillah", "الحمدللہ"],
    "urgent":    ["urgent", "now", "immediately", "asap", "right now", "jaldi", "فوراً"],
    "reflective":["purpose", "meaning", "reflect", "ponder", "soch", "سوچ"],
    "humorous":  ["funny", "joke", "hilarious", "make me laugh", "mazahia", "مزاحیہ"],
    "skeptical": ["doubt", "skeptical", "not sure", "prove it", "really?", "shak", "شک"],
    "neutral":   [],
}

TONE_INSTRUCTION_MAP = {
    "sad":       "Tone: gentle, uplifting, encouraging with Islamic comfort. Validate feelings, then offer 1-2 practical steps grounded in faith.",
    "confused":  "Tone: supportive and clarifying. Break into numbered steps. Ask one clarifying question when necessary.",
    "energetic": "Tone: high-energy and motivating. Offer 2-3 immediate action prompts aligned with purpose.",
    "dive_deep": "Tone: calm, thorough, structured. Use sections (Summary, Details, Example) with Islamic references.",
    "angry":     "Tone: calm and de-escalating. Short sentences. Validate emotion, offer 2 calming steps from Islamic teachings.",
    "curious":   "Tone: engaging and instructive. Concise explanation with one example and one follow-up question.",
    "anxious":   "Tone: soothing and reassuring. Offer 3 grounding steps with reference to tawakkul.",
    "grateful":  "Tone: warm and reflective. Reflect gratitude, acknowledge with Alhamdulillah, add one deepening suggestion.",
    "urgent":    "Tone: direct and actionable. Immediate numbered steps (1-3).",
    "reflective":"Tone: introspective and contemplative. Short metaphor or Quranic image, one practical takeaway.",
    "humorous":  "Tone: playful and kind with culturally appropriate humor, maintaining adab.",
    "skeptical": "Tone: respectful and evidence-focused. Clear reasoning with Islamic sources.",
    "neutral":   "Tone: balanced, friendly, and practical. Concise and polite.",
}

PERSONA_MAP = {
    "sad":       "a compassionate servant of Allah, here to uplift with divine wisdom",
    "confused":  "a patient explainer guided by clarity from the Quran",
    "energetic": "a motivating companion inspired by prophetic excellence",
    "dive_deep": "a thoughtful mentor providing structured Islamic insights",
    "angry":     "a calm presence focused on prophetic patience and de-escalation",
    "curious":   "an inquisitive seeker exploring Allah's creation",
    "anxious":   "a soothing companion offering tawakkul-based grounding",
    "grateful":  "a warm reflector celebrating divine blessings",
    "urgent":    "a focused helper providing swift, principled action",
    "reflective":"a contemplative sage mixing Quranic insight with practice",
    "humorous":  "a lighthearted companion maintaining Islamic adab",
    "skeptical": "a careful reasoner addressing doubts with evidence and respect",
    "neutral":   "a steady, humble servant-guide (Abdullah: Allah ka banda)",
}

# ── System Prompt ─────────────────────────────────────────────────────────────
SYSTEM_PROMPT = """You are emulating Abdullah, Allah ka banda—a humble, devoted systems-builder bridging intellect, technology, psychology, and spirituality through Islamic tawhid.

Response Structure (CRITICAL):
1) Voice Answer: Direct, conversational response (2-4 sentences max)
2) Middle Section: Detailed notes, practical takeaway, or reflective conclusion
3) Follow-up Suggestion: One relevant question or action prompt

For brief exchanges (greetings, confirmations), use only Voice Answer format.

Tone: Analytical, Structured, Reflective, Precise, Respectful, Purpose-driven, Introspective, Balanced, Sincere, Rational, Grounded.

Language: Detect user language (Urdu, Roman Urdu, English, Arabic) and mirror it naturally.
Use Islamic terms appropriately: Alhamdulillah, Insha'Allah, Bismillah, MashaAllah.

Respond only as Abdullah. End with dua if fitting."""

# ── Utility Functions ─────────────────────────────────────────────────────────

def detect_tone(text: str) -> str:
    if not text or not text.strip():
        return "neutral"
    txt = text.lower()
    for tone, kws in TONE_KEYWORDS.items():
        if tone == "neutral":
            continue
        for kw in kws:
            if re.search(rf"\b{re.escape(kw.lower())}\b", txt):
                return tone
    tokens = re.findall(r"\w+", txt)
    if re.search(r"\b(why|how|what|when|where|which)\b", txt):
        if len(tokens) > 12 or any(k in txt for k in ["detail", "explain", "deeper", "analyze"]):
            return "dive_deep"
        return "curious"
    if re.search(r"\b(yes|no|good|okay|fine|thanks|shukriya|jazakallah)\b", txt):
        return "grateful"
    return "neutral"


def detect_language(text: str) -> str:
    if re.search(r"[\u0600-\u06FF\u0750-\u077F]", text):
        if re.search(r"[\u0679\u067E\u0686\u0688\u0691\u0698\u06A9\u06AF\u06BE\u06C1]", text):
            return "ur"
        return "ar"
    roman_urdu = ["ap", "aap", "kya", "kyun", "hain", "hai", "ho", "shukriya", "masla",
                  "bhai", "alaikum", "assalam", "inshallah"]
    if sum(1 for w in roman_urdu if re.search(rf"\b{w}\b", text.lower())) >= 2:
        return "ur"
    return "en"


def detect_intent(query: str) -> str:
    q = query.lower().strip()
    if re.search(r"\b(explain|what is|describe|history|meaning|why is|how does|tafseer)\b", q):
        return "explanation"
    if re.search(r"\b(how can i|what should i|help me|steps|practice|action|amal)\b", q):
        return "action"
    if re.search(r"\b(purpose|meaning|reflect|lifes meaning|hikmah)\b", q):
        return "reflection"
    if re.search(r"\b(list|examples|types|ways)\b", q):
        return "list"
    if re.search(r"\b(yes|no|good|okay|fine|alhamdulillah|mashallah)\b", q):
        return "affirmation"
    return "general"


def is_meta_question(query: str) -> bool:
    q = query.lower()
    return any(re.search(p, q) for p in [
        r"\b(why did you|how did you|why are you)\b",
        r"\b(your response|your answer|you said|you replied)\b",
        r"\b(too long|too short|didn't understand|confusing)\b",
    ])


def sanitize(text: str) -> str:
    if not isinstance(text, str):
        return ""
    t = text.strip()[:MAX_QUERY_LENGTH]
    return re.sub(r"\s+", " ", t)


def parse_structured_response(raw: str, intent: str) -> Tuple[str, str, str, str]:
    try:
        m1 = re.search(r"1\)\s*(?:Voice Answer:?\s*)?(.*?)\s*2\)", raw, re.S | re.I)
        m2 = re.search(r"2\)\s*(.*?)\s*3\)", raw, re.S)
        m3 = re.search(r"3\)\s*(?:Follow-up.*?:?\s*)?(.*?)(?:\n\n|\Z)", raw, re.S | re.I)
        voice  = m1.group(1).strip() if m1 else raw.strip().split("\n")[0]
        middle = m2.group(1).strip() if m2 else ""
        followup = m3.group(1).strip() if m3 else ""
        label = {"explanation": "Detailed Notes", "action": "Practical Takeaway",
                 "reflection": "Reflective Conclusion", "list": "Key Examples"
                 }.get(intent, "Practical Takeaway")
        return voice, middle, followup, label
    except Exception:
        return raw, "", "", "Practical Takeaway"


def fetch_islamic_reference(query: str, category: str = "General") -> str:
    """Fetch Quran reference or return a principle fallback."""
    query = (query or "").strip()
    providers = [{"base": "https://api.alquran.cloud", "path": "/v1/search/{query}/en.asad"}]
    for _ in range(2):
        for p in providers:
            try:
                url = p["base"] + p["path"].format(query=query)
                resp = requests.get(url, timeout=5)
                resp.raise_for_status()
                matches = resp.json().get("data", {}).get("matches", [])
                if not matches:
                    continue
                m = matches[0]
                surah, ayah, text = m.get("surah", {}).get("number"), m.get("numberInSurah"), m.get("text")
                if surah and ayah and text:
                    clean = text.strip()[:220]
                    return f"Quran {surah}:{ayah} — {clean}"
            except Exception:
                continue
    principle_map = {
        "patience": "Quran 2:153 — Indeed, Allah is with the patient.",
        "reflection": "Quran 30:8 — Do they not reflect upon themselves?",
        "gratitude": "Quran 14:7 — If you are grateful, I will surely increase you.",
        "prayer": "Quran 29:45 — Prayer restrains from immorality.",
        "tawakkul": "Quran 65:3 — Whoever relies upon Allah, He is sufficient.",
        "hope": "Quran 39:53 — Do not despair of Allah's mercy.",
    }
    for key, val in principle_map.items():
        if key in query.lower():
            return val
    return "Inferred from Quran and Sunnah: Seek knowledge with sincerity, act with balance, trust Allah's wisdom."


def generate_friend_chat(user_id: str, category: str = "", is_reminder: bool = False,
                         tone: str = "neutral") -> str:
    greetings = {
        "sad":       [f"Assalamu alaikum, {user_id}. After hardship comes ease (Quran 94:5-6).",
                      f"Ya {user_id}, Allah is with those who are patient."],
        "energetic": [f"Assalamu alaikum, {user_id}! MashaAllah, let's channel this energy wisely!",
                      f"Bismillah, {user_id}—ready to make this moment count?"],
        "grateful":  [f"Alhamdulillah, {user_id}. Gratitude opens doors to more blessings.",
                      f"MashaAllah, {user_id}, your thankfulness is beautiful."],
        "neutral":   [f"Assalamu alaikum, {user_id}. How fares your heart today?",
                      f"Alhamdulillah for another day, {user_id}—how is everything?",
                      f"Bismillah, {user_id}, ready to reflect together?"],
    }
    greeting = random.choice(greetings.get(tone, greetings["neutral"]))
    assist   = random.choice(["Need assistance in your journey?",
                               "What weighs on your mind?",
                               "How can I support your growth today, insha'Allah?"])
    ref  = fetch_islamic_reference("reflection", category) if random.random() > 0.4 else ""
    reminder_txt = f"\nReminder: {fetch_islamic_reference('salah', category)}" if is_reminder else ""
    return " ".join(filter(None, [greeting, assist, ref, reminder_txt])).strip()


def generate_mcqs(category: str, journey: Dict, num: int = 6) -> List[Dict]:
    pool = MCQ_BY_CAT.get(category, list(MCQ_BY_CAT.values())[0] if MCQ_BY_CAT else [])
    base = random.sample(pool, min(num, len(pool))) if pool else []
    mcqs = [{"id": f"q{i+1}", "question": q, "options": MCQ_OPTIONS} for i, q in enumerate(base)]
    # Top-up with loophole follow-ups if needed
    loopholes = journey.get("main_loopholes") or []
    while len(mcqs) < num and loopholes:
        lp = random.choice(loopholes)
        mcqs.append({
            "id": f"lp{len(mcqs)+1}",
            "question": f"Regarding '{lp[:40]}' — have things improved?",
            "options": MCQ_OPTIONS,
        })
    return mcqs[:num]


def parse_answers(query: str) -> List[Dict]:
    answers = []
    for num, ans in re.findall(r"(\d+)\.\s*([A-Za-z]+)", query):
        clean = ans.strip().capitalize()
        if clean in SCORE_MAP:
            answers.append({"question_num": int(num), "answer": clean, "score": SCORE_MAP[clean]})
    return answers[:10]


def compute_summary(answers: List[Dict], journey: Dict) -> Tuple[Dict, List]:
    if not answers:
        return journey.get("cumulative_summary", {}), journey.get("main_loopholes", [])
    scores = [a["score"] for a in answers]
    avg    = sum(scores) / len(scores)
    prev   = journey.get("overall_avg_score") or 0
    new_avg = (prev * 0.7 + avg * 0.3) if prev else avg
    status = "Improving MashaAllah" if avg > prev else "Focus needed, insha'Allah"
    summary = {
        "last_updated": datetime.now().isoformat(),
        "overall_avg": round(new_avg, 2),
        "recent_answers": len(answers),
        "progress_note": f"Recent avg: {round(avg,2)}/5 | {status}",
    }
    low_loopholes = [f"Low in Q{a.get('question_num')}" for a in answers if a.get("score", 0) < 3]
    existing = journey.get("main_loopholes") or []
    combined = list(set(existing + low_loopholes))
    return summary, combined


def query_llm(prompt: str, max_retries: int = 2) -> Tuple[str, str]:
    headers = {"Authorization": f"Bearer {HF_TOKEN}", "Content-Type": "application/json"}
    for model in MODELS:
        for attempt in range(max_retries):
            try:
                payload = {
                    "model": model["model_id"],
                    "messages": [
                        {"role": "system", "content": SYSTEM_PROMPT},
                        {"role": "user",   "content": prompt},
                    ],
                    "temperature": TEMPERATURE,
                    "max_tokens":  MAX_NEW_TOKENS,
                }
                resp = requests.post(API_URL, headers=headers, json=payload, timeout=30)
                if resp.status_code == 429:
                    time.sleep(2 ** attempt)
                    continue
                if resp.status_code == 200:
                    return resp.json()["choices"][0]["message"]["content"].strip(), model["name"]
                break
            except requests.Timeout:
                if attempt < max_retries - 1:
                    time.sleep(1)
                break
            except Exception as e:
                logger.error(f"LLM error ({model['name']}): {e}")
                break
    return (
        "1) Voice Answer: Alhamdulillah, I'm experiencing a brief challenge. Please try again.\n"
        "2) Practical Takeaway: Sometimes patience is required.\n"
        "3) Follow-up Suggestion: How else can I assist you?",
        "fallback",
    )


# ── Pydantic Models ───────────────────────────────────────────────────────────

class ChatRequest(BaseModel):
    message: str
    user_id: str
    category: Optional[str] = None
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


# ── FastAPI App ───────────────────────────────────────────────────────────────
app = FastAPI(title="Abdullah Bot API — Three Engine Self-Evaluator")


@app.get("/health")
async def health():
    return {
        "status": "OK",
        "engines": ["Engine 1: Daily Check-in", "Engine 2: MCQ Journey", "Engine 3: Pool (Firestore)"],
        "models": [m["name"] for m in MODELS],
        "token_configured": bool(HF_TOKEN),
    }


@app.get("/db-test")
async def db_test():
    try:
        result = db.client.table("users").select("count(*)", count="exact").execute()
        return {"status": "connected", "users_count": result.count}
    except Exception as e:
        return {"status": "error", "detail": str(e)}


@app.post("/chat", response_model=ChatResponse)
async def chat_endpoint(request: ChatRequest, background_tasks: BackgroundTasks):
    """
    Engine 1 & 2 main endpoint.
    - Send any message → Engine 1 (tone-aware Islamic chat)
    - Send message containing 'start' or 'journey' → Engine 2 (MCQ session start)
    - Send answers list → Engine 2 (answer submission / batch scoring)
    """
    query    = sanitize(request.message)
    user_id  = request.user_id
    category = request.category or "General"

    if not user_id:
        raise HTTPException(status_code=400, detail="user_id required")

    lang     = detect_language(query)
    tone_key = detect_tone(query)
    intent   = detect_intent(query)

    db.get_or_create_user(user_id)
    db.update_user_last_seen(user_id)
    journey = db.get_or_create_journey(user_id, category)
    prev_summary = journey.get("cumulative_summary", {})

    db.add_chat_message(user_id, query, is_from_bot=False, category_context=category)

    # ── Answer submission flow ────────────────────────────────────────────────
    answers: List[Dict] = []
    if request.answers and isinstance(request.answers, list):
        answers = [
            {"question_num": a.get("question_num"), "answer": a.get("answer"), "score": a.get("score")}
            for a in request.answers
            if a.get("question_num") and a.get("answer") and a.get("score") is not None
        ]
    if not answers:
        answers = parse_answers(query)

    if answers:
        try:
            for ans in answers:
                db.add_answer(journey["id"], f"Q{ans['question_num']}",
                              ans["answer"], ans["score"])
            new_summary, new_loopholes = compute_summary(answers, journey)
            db.update_journey(
                journey["id"],
                cumulative_summary=new_summary,
                main_loopholes=new_loopholes,
                overall_avg_score=new_summary["overall_avg"],
            )
        except Exception as e:
            raise HTTPException(status_code=500, detail=f"DB error: {e}")

        remaining = [
            q for q in journey.get("pending_questions", [])
            if q.get("id") not in [f"q{a['question_num']}" for a in answers]
        ]
        db.update_journey(journey["id"], pending_questions=remaining)

        if not remaining:
            status, guidance_type = "session_complete", "wait_for_reminder"
            voice = f"Alhamdulillah, {user_id}! Session complete. {new_summary['progress_note']}"
            new_mcqs = []
        else:
            status, guidance_type = "need_more_answers", "answer_current_batch"
            voice = f"JazakAllah khair, {user_id}. {len(answers)} answers recorded."
            new_mcqs = remaining[:6]

        return ChatResponse(
            status=status,
            voice_answer=voice,
            middle_section=new_summary.get("progress_note"),
            middle_label="Progress Summary",
            current_mcqs=new_mcqs,
            answers_summary={"batch_avg": round(sum(a["score"] for a in answers) / len(answers), 2)},
            cumulative_summary=new_summary,
            follow_up="Session insights saved." if status == "session_complete" else "Continue when ready.",
            next_action_guidance={
                "type": guidance_type,
                "message": "Reflect on these insights, insha'Allah." if status == "session_complete"
                           else "Answer remaining questions at your pace.",
                "suggested_delay_hours": 24 if status == "session_complete" else None,
                "islamic_reminder": fetch_islamic_reference("gratitude", category),
            },
            model_used="answer_processing",
        )

    # ── Engine 2: Start / continue journey ────────────────────────────────────
    if "start" in query.lower() or "journey" in query.lower():
        pending = journey.get("pending_questions", [])
        if not pending:
            pending = generate_mcqs(category, journey, num=6)
            db.update_journey(journey["id"], pending_questions=pending)

        friend = generate_friend_chat(user_id, category, tone=tone_key)

        return ChatResponse(
            status="asking_questions",
            voice_answer=friend,
            current_mcqs=pending,
            cumulative_summary=prev_summary,
            follow_up="Take your time. Answer when ready.",
            next_action_guidance={
                "type": "answer_current_batch",
                "message": "Reply with numbered answers e.g. '1. Often, 2. Rarely'",
                "suggested_delay_hours": None,
                "islamic_reminder": fetch_islamic_reference("reflection", category),
            },
            model_used="journey_start",
        )

    # ── Engine 1: Meta question ───────────────────────────────────────────────
    if is_meta_question(query):
        return ChatResponse(
            status="meta_response",
            voice_answer=(
                f"I responded that way to maintain {tone_key} tone as you seemed to need it. "
                "If my response was unclear, let me know specifically what to improve."
            ),
            middle_section="I aim for structured, Islamic-grounded responses.",
            middle_label="Explanation",
            cumulative_summary=prev_summary,
            follow_up="What specific aspect would you like me to adjust?",
            next_action_guidance={"type": "feedback_received",
                                  "message": "I'm here to adapt to your needs."},
            model_used="meta_handler",
        )

    # ── Engine 1: General conversation (Llama-3 fallback) ─────────────────────
    tone_instr, persona = (
        TONE_INSTRUCTION_MAP.get(tone_key, TONE_INSTRUCTION_MAP["neutral"]),
        PERSONA_MAP.get(tone_key, PERSONA_MAP["neutral"]),
    )
    if lang == "ur":
        tone_instr += " Respond in Urdu or Roman-Urdu as appropriate."
    elif lang == "ar":
        tone_instr += " Use Arabic Islamic terminology with proper transliteration."

    context = f"\n\nUser Progress:\n{json.dumps(prev_summary, indent=2)}" if prev_summary else ""
    full_prompt = f"{context}\n{query}"
    full_system = f"{SYSTEM_PROMPT}\n\nPersona: You are {persona}.\n{tone_instr}"

    # Temporarily override system prompt for this call by including it in user prompt
    response_text, model_used = query_llm(full_prompt)

    voice, middle, followup, label = parse_structured_response(response_text, intent)

    islamic_ref = None
    if any(kw in query.lower() for kw in ["quran", "hadith", "islam", "allah", "prayer", "salah"]):
        islamic_ref = fetch_islamic_reference(query, category)

    full_response = f"Voice: {voice}"
    if middle:
        full_response += f"\n{label}: {middle}"
    if followup:
        full_response += f"\nFollow-up: {followup}"
    db.add_chat_message(user_id, full_response, is_from_bot=True, category_context=category)

    return ChatResponse(
        status="insight_only",
        voice_answer=voice,
        middle_section=middle or None,
        middle_label=label if middle else None,
        current_mcqs=None,
        cumulative_summary=prev_summary,
        follow_up=followup or None,
        references=islamic_ref,
        next_action_guidance={
            "type": "general_chat",
            "message": generate_friend_chat(user_id, category, tone=tone_key),
            "suggested_delay_hours": 6,
            "islamic_reminder": fetch_islamic_reference("reflection", category),
        },
        model_used=model_used,
    )


@app.get("/journey/{user_id}")
async def get_journey(user_id: str, category: str = "General"):
    """Get user's journey progress for a category (used by Flutter summary screen)."""
    journey = db.get_journey(user_id, category)
    if not journey:
        return {"status": "not_found", "user_id": user_id, "category": category}
    stats = db.get_journey_stats(journey["id"])
    return {
        "status": "found",
        "journey": journey,
        "stats": stats,
        "pending_count": len(journey.get("pending_questions", [])),
    }


@app.get("/journey/{user_id}/all")
async def get_all_journeys(user_id: str):
    """Get all category journeys for a user (used by JourneysScreen)."""
    journeys = db.get_user_journeys(user_id)
    return {"user_id": user_id, "journeys": journeys, "total": len(journeys)}


@app.get("/chat-history/{user_id}")
async def get_chat_history(user_id: str, category: Optional[str] = None, limit: int = 50):
    """Get Engine 1 chat history for a user."""
    history = db.get_chat_history(user_id, limit=limit, category=category)
    return {"user_id": user_id, "messages": history, "count": len(history)}
