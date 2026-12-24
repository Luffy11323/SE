# deploy/huggingface/db_helper.py
# Updated for the NEW Supabase-only schema (profiles, UUID user_id everywhere).
# Upload this file to your Hugging Face Space to replace the existing db_helper.py.

import os
from datetime import datetime
from typing import Optional, List, Dict

from dotenv import load_dotenv
from supabase import create_client, Client

load_dotenv()


class DB:
    """Supabase helper aligned with deploy/supabase/schema.sql."""

    def __init__(self):
        load_dotenv()
        url = os.getenv("SUPABASE_URL", "").rstrip("/")
        key = os.getenv("SUPABASE_SERVICE_KEY", "")
        if not url:
            raise ValueError("SUPABASE_URL not set in HF Variables")
        if not key:
            raise ValueError("SUPABASE_SERVICE_KEY not set in HF Secrets")
        self.url = url
        self.client: Client = create_client(url, key)

    # ==================== PROFILES ====================

    def get_user(self, user_id: str) -> Optional[dict]:
        """Get profile row by Supabase Auth UUID."""
        result = (
            self.client.table("profiles")
            .select("*")
            .eq("id", user_id)
            .execute()
        )
        return result.data[0] if result.data else None

    def get_or_create_user(self, user_id: str, email: Optional[str] = None) -> dict:
        """Ensure a profiles row exists for this authenticated UUID."""
        existing = self.get_user(user_id)
        if existing:
            return existing
        payload = {"id": user_id}
        if email:
            payload["email"] = email
        result = self.client.table("profiles").upsert(payload).execute()
        return result.data[0] if result.data else {"id": user_id}

    def update_user_last_seen(self, user_id: str) -> Optional[dict]:
        """Touch updated_at on the user's profile."""
        result = (
            self.client.table("profiles")
            .update({"updated_at": datetime.utcnow().isoformat()})
            .eq("id", user_id)
            .execute()
        )
        return result.data[0] if result.data else None

    # ==================== JOURNEYS ====================

    def create_journey(self, user_id: str, category: str) -> Optional[dict]:
        data = {"user_id": user_id, "category": category, "status": "active"}
        result = self.client.table("journeys").insert(data).execute()
        return result.data[0] if result.data else None

    def get_journey(self, user_id: str, category: str) -> Optional[dict]:
        result = (
            self.client.table("journeys")
            .select("*")
            .eq("user_id", user_id)
            .eq("category", category)
            .execute()
        )
        return result.data[0] if result.data else None

    def get_or_create_journey(self, user_id: str, category: str) -> dict:
        journey = self.get_journey(user_id, category)
        if journey:
            return journey
        return self.create_journey(user_id, category) or {}

    def update_journey(self, journey_id: str, **kwargs) -> Optional[dict]:
        kwargs["last_active_at"] = datetime.utcnow().isoformat()
        result = (
            self.client.table("journeys")
            .update(kwargs)
            .eq("id", journey_id)
            .execute()
        )
        return result.data[0] if result.data else None

    # ==================== MCQ ANSWERS ====================

    def add_answer(
        self,
        journey_id: str,
        user_id: str,
        question: str,
        answer: str,
        score: int,
        batch_number: Optional[int] = None,
    ) -> Optional[dict]:
        data = {
            "journey_id": journey_id,
            "user_id": user_id,
            "question_text": question,
            "answer_text": answer,
            "score": score,
            "batch_number": batch_number,
        }
        result = self.client.table("mcq_answers").insert(data).execute()
        return result.data[0] if result.data else None

    # ==================== CHAT HISTORY ====================

    def add_chat_message(
        self,
        user_id: str,
        content: str,
        is_from_bot: bool = False,
        category_context: Optional[str] = None,
    ) -> Optional[dict]:
        data = {
            "user_id": user_id,
            "message_type": "bot" if is_from_bot else "user",
            "content": content,
            "category_context": category_context,
        }
        result = self.client.table("chat_history").insert(data).execute()
        return result.data[0] if result.data else None

    def get_user_messages(self, user_id: str, limit: int = 5) -> List[Dict]:
        try:
            result = (
                self.client.table("chat_history")
                .select("*")
                .eq("user_id", user_id)
                .order("happened_at", desc=True)
                .limit(limit)
                .execute()
            )
            return result.data or []
        except Exception as e:
            print(f"Error fetching user messages: {e}")
            return []
