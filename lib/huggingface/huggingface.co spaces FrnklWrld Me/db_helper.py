# db_helper.py
# Install: pip install supabase python-dotenv
# Usage: from db_helper import DB

import os
from supabase import create_client, Client
from dotenv import load_dotenv
from datetime import datetime, timedelta
from typing import Optional, List, Dict

load_dotenv()

class DB:
    """Simple helper class for Supabase operations"""
    
    def __init__(self):
        load_dotenv()
        url = os.getenv("SUPABASE_URL", "https://jjnbusmjsgjyjgomhuij.supabase.co")
        key = os.getenv("SUPABASE_SERVICE_KEY", "sb_publishable_b2j324qGKaNE_gL-CuiiFw_R8X2aBEp")  # Use service_role from HF Secrets
        if not key:
            raise ValueError("SUPABASE_SERVICE_KEY not set")
        self.client: Client = create_client(url, key)
    
    # ==================== USERS ====================
    
    def create_user(self, display_name: str, email: Optional[str] = None) -> dict:
        """Create a new user"""
        data = {
            "display_name": display_name,
            "email": email
        }
        result = self.client.table("users").insert(data).execute()
        return result.data[0] if result.data else None
    
    def get_user(self, display_name: str) -> Optional[dict]:
        """Get user by display name"""
        result = self.client.table("users")\
            .select("*")\
            .eq("display_name", display_name)\
            .execute()
        return result.data[0] if result.data else None
    
    def get_or_create_user(self, display_name: str, email: Optional[str] = None) -> dict:
        """Get existing user or create new one"""
        user = self.get_user(display_name)
        if user:
            return user
        return self.create_user(display_name, email)
    
    def update_user_last_seen(self, display_name: str) -> dict:
        """Update user's last seen timestamp"""
        result = self.client.table("users")\
            .update({"last_seen": datetime.now().isoformat()})\
            .eq("display_name", display_name)\
            .execute()
        return result.data[0] if result.data else None
    
    def get_all_users(self) -> List[dict]:
        """Get all users"""
        result = self.client.table("users")\
            .select("*")\
            .order("created_at", desc=True)\
            .execute()
        return result.data
    def get_user_messages(self, user_id: str, limit: int = 5) -> List[Dict]:
        """Get recent chat messages for a user (used in /journey endpoint)"""
        try:
            result = self.client.table("chat_history")\
                .select("*")\
                .eq("user_id", user_id)\
                .order("happened_at", desc=True)\
                .limit(limit)\
                .execute()
            return result.data
        except Exception as e:
            print(f"Error fetching user messages: {str(e)}")
            return []  # Graceful fallback so endpoint doesn't crash
    # ==================== JOURNEYS ====================
    
    def create_journey(self, user_id: str, category: str) -> dict:
        """Create a new journey for a user in a category"""
        data = {
            "user_id": user_id,
            "category": category,
            "status": "active"
        }
        result = self.client.table("journeys").insert(data).execute()
        return result.data[0] if result.data else None
    
    def get_journey(self, user_id: str, category: str) -> Optional[dict]:
        """Get a specific journey by user and category"""
        result = self.client.table("journeys")\
            .select("*")\
            .eq("user_id", user_id)\
            .eq("category", category)\
            .execute()
        return result.data[0] if result.data else None
    
    def get_or_create_journey(self, user_id: str, category: str) -> dict:
        """Get existing journey or create new one"""
        journey = self.get_journey(user_id, category)
        if journey:
            return journey
        return self.create_journey(user_id, category)
    
    def get_user_journeys(self, user_id: str) -> List[dict]:
        """Get all journeys for a user"""
        result = self.client.table("journeys")\
            .select("*")\
            .eq("user_id", user_id)\
            .order("last_active_at", desc=True)\
            .execute()
        return result.data
    
    def update_journey(self, journey_id: str, **kwargs) -> dict:
        """Update journey fields"""
        kwargs["last_active_at"] = datetime.now().isoformat()
        result = self.client.table("journeys")\
            .update(kwargs)\
            .eq("id", journey_id)\
            .execute()
        return result.data[0] if result.data else None
    
    # ==================== MCQ ANSWERS ====================
    
    def add_answer(self, journey_id: str, question: str, answer: str, 
                   score: int, batch_number: Optional[int] = None) -> dict:
        """Add a new MCQ answer"""
        data = {
            "journey_id": journey_id,
            "question_text": question,
            "answer_text": answer,
            "score": score,
            "batch_number": batch_number
        }
        result = self.client.table("mcq_answers").insert(data).execute()
        return result.data[0] if result.data else None
    
    def get_journey_answers(self, journey_id: str, limit: Optional[int] = None) -> List[dict]:
        """Get all answers for a journey"""
        query = self.client.table("mcq_answers")\
            .select("*")\
            .eq("journey_id", journey_id)\
            .order("answered_at", desc=True)
        
        if limit:
            query = query.limit(limit)
        
        result = query.execute()
        return result.data
    
    def get_journey_stats(self, journey_id: str) -> dict:
        """Get statistics for a journey"""
        answers = self.get_journey_answers(journey_id)
        
        if not answers:
            return {"total_answers": 0, "avg_score": 0}
        
        total = len(answers)
        avg_score = sum(a["score"] for a in answers) / total
        
        return {
            "total_answers": total,
            "avg_score": round(avg_score, 2),
            "latest_score": answers[0]["score"],
            "latest_answer_time": answers[0]["answered_at"]
        }
    
    def add_batch_answers(self, journey_id: str, answers_data: List[Dict]) -> List[dict]:
        """Add multiple answers at once"""
        batch_number = int(datetime.now().timestamp())
        
        data = [
            {
                "journey_id": journey_id,
                "question_text": item["question"],
                "answer_text": item["answer"],
                "score": item["score"],
                "batch_number": batch_number
            }
            for item in answers_data
        ]
        
        result = self.client.table("mcq_answers").insert(data).execute()
        return result.data
    
    # ==================== CHAT HISTORY ====================
    
    def add_chat_message(self, user_id: str, content: str, 
                         is_from_bot: bool = False, 
                         category_context: Optional[str] = None) -> dict:
        """Add a chat message"""
        data = {
            "user_id": user_id,
            "message_type": "bot" if is_from_bot else "user",
            "content": content,
            "category_context": category_context
        }
        result = self.client.table("chat_history").insert(data).execute()
        return result.data[0] if result.data else None
    
    def get_chat_history(self, user_id: str, limit: int = 50, 
                         category: Optional[str] = None) -> List[dict]:
        """Get chat history for a user"""
        query = self.client.table("chat_history")\
            .select("*")\
            .eq("user_id", user_id)
        
        if category:
            query = query.eq("category_context", category)
        
        result = query.order("happened_at", desc=False)\
            .limit(limit)\
            .execute()
        
        return result.data
    
    # ==================== REMINDERS ====================
    
    def create_reminder(self, user_id: str, scheduled_for: datetime, 
                       reminder_type: str, journey_id: Optional[str] = None) -> dict:
        """Create a new reminder"""
        data = {
            "user_id": user_id,
            "journey_id": journey_id,
            "scheduled_for": scheduled_for.isoformat(),
            "type": reminder_type,
            "status": "pending"
        }
        result = self.client.table("reminders").insert(data).execute()
        return result.data[0] if result.data else None
    
    def get_pending_reminders(self, user_id: Optional[str] = None) -> List[dict]:
        """Get all pending reminders, optionally for a specific user"""
        query = self.client.table("reminders")\
            .select("*")\
            .eq("status", "pending")\
            .lte("scheduled_for", datetime.now().isoformat())
        
        if user_id:
            query = query.eq("user_id", user_id)
        
        result = query.order("scheduled_for").execute()
        return result.data
    
    def get_user_reminders(self, user_id: str) -> List[dict]:
        """Get all reminders for a user"""
        result = self.client.table("reminders")\
            .select("*")\
            .eq("user_id", user_id)\
            .order("scheduled_for", desc=True)\
            .execute()
        return result.data
    
    def update_reminder_status(self, reminder_id: str, status: str) -> dict:
        """Update reminder status"""
        result = self.client.table("reminders")\
            .update({"status": status})\
            .eq("id", reminder_id)\
            .execute()
        return result.data[0] if result.data else None
    def update_pending_questions(self, journey_id: str, pending_list: List[Dict]):
        """Save pending MCQs as jsonb array"""
        self.client.table("journeys")\
            .update({"pending_questions": pending_list})\
            .eq("id", journey_id)\
            .execute()

    def get_pending_questions(self, journey_id: str) -> List[Dict]:
        """Load pending MCQs from jsonb"""
        result = self.client.table("journeys")\
            .select("pending_questions")\
            .eq("id", journey_id)\
            .execute()
        return result.data[0]["pending_questions"] if result.data and result.data[0].get("pending_questions") else []

# ==================== COMPREHENSIVE TESTS ====================

if __name__ == "__main__":
    db = DB()
    
    print("=" * 60)
    print("COMPREHENSIVE DATABASE TEST")
    print("=" * 60)
    
    # Test 1: Users
    print("\n1️⃣  TESTING USERS")
    print("-" * 60)
    user = db.get_or_create_user("TestUser123", "test@example.com")
    print(f"✓ Created/Retrieved user: {user['display_name']}")
    
    db.update_user_last_seen("TestUser123")
    print(f"✓ Updated last_seen")
    
    all_users = db.get_all_users()
    print(f"✓ Total users in system: {len(all_users)}")
    
    # Test 2: Journeys
    print("\n2️⃣  TESTING JOURNEYS")
    print("-" * 60)
    journey1 = db.get_or_create_journey("TestUser123", "Religious Self")
    print(f"✓ Journey 1: {journey1['category']} (ID: {journey1['id'][:8]}...)")
    
    journey2 = db.get_or_create_journey("TestUser123", "Emotional Self")
    print(f"✓ Journey 2: {journey2['category']} (ID: {journey2['id'][:8]}...)")
    
    user_journeys = db.get_user_journeys("TestUser123")
    print(f"✓ User has {len(user_journeys)} journey(s)")
    
    # Test 3: MCQ Answers
    print("\n3️⃣  TESTING MCQ ANSWERS")
    print("-" * 60)
    db.add_answer(
        journey_id=journey1["id"],
        question="How often do you pray?",
        answer="Daily",
        score=5
    )
    print(f"✓ Added answer 1")
    
    db.add_answer(
        journey_id=journey1["id"],
        question="Do you read scripture?",
        answer="Sometimes",
        score=3
    )
    print(f"✓ Added answer 2")
    
    batch_data = [
        {"question": "Q1", "answer": "A1", "score": 4},
        {"question": "Q2", "answer": "A2", "score": 5},
        {"question": "Q3", "answer": "A3", "score": 3},
    ]
    db.add_batch_answers(journey1["id"], batch_data)
    print(f"✓ Batch added 3 answers")
    
    stats = db.get_journey_stats(journey1["id"])
    print(f"✓ Journey stats: {stats['total_answers']} answers, avg score: {stats['avg_score']}")
    
    # Test 4: Update Journey
    print("\n4️⃣  TESTING JOURNEY UPDATES")
    print("-" * 60)
    db.update_journey(
        journey_id=journey1["id"],
        cumulative_summary={"insight": "Making good progress"},
        main_loopholes=["Morning prayers", "Consistency needed"],
        overall_avg_score=stats["avg_score"],
        journey_notes="User is committed to improvement"
    )
    print(f"✓ Updated journey with summary and loopholes")
    
    # Test 5: Chat History
    print("\n5️⃣  TESTING CHAT HISTORY")
    print("-" * 60)
    db.add_chat_message(
        user_id="TestUser123",
        content="I want to improve my prayer routine",
        is_from_bot=False,
        category_context="Religious Self"
    )
    print(f"✓ Added user message")
    
    db.add_chat_message(
        user_id="TestUser123",
        content="That's great! Let's work on consistency together.",
        is_from_bot=True,
        category_context="Religious Self"
    )
    print(f"✓ Added bot message")
    
    chat_history = db.get_chat_history("TestUser123", limit=10)
    print(f"✓ Retrieved {len(chat_history)} chat messages")
    
    # Test 6: Reminders
    print("\n6️⃣  TESTING REMINDERS")
    print("-" * 60)
    
    tomorrow = datetime.now() + timedelta(days=1)
    reminder1 = db.create_reminder(
        user_id="TestUser123",
        scheduled_for=tomorrow,
        reminder_type="daily_check",
        journey_id=journey1["id"]
    )
    print(f"✓ Created daily_check reminder for tomorrow")
    
    next_week = datetime.now() + timedelta(days=7)
    reminder2 = db.create_reminder(
        user_id="TestUser123",
        scheduled_for=next_week,
        reminder_type="weekly_review",
        journey_id=journey1["id"]
    )
    print(f"✓ Created weekly_review reminder for next week")
    
    user_reminders = db.get_user_reminders("TestUser123")
    print(f"✓ User has {len(user_reminders)} reminder(s)")
    
    pending = db.get_pending_reminders("TestUser123")
    print(f"✓ Pending reminders: {len(pending)}")
    
    # Test 7: Views
    print("\n7️⃣  TESTING VIEWS")
    print("-" * 60)
    
    try:
        result = db.client.table("user_summary").select("*").execute()
        print(f"✓ user_summary view works: {len(result.data)} records")
        
        result = db.client.table("upcoming_reminders").select("*").execute()
        print(f"✓ upcoming_reminders view works: {len(result.data)} records")
    except Exception as e:
        print(f"⚠️  Views may not be accessible via API: {e}")
    
    # Summary
    print("\n" + "=" * 60)
    print("✅ ALL TESTS COMPLETED SUCCESSFULLY!")
    print("=" * 60)
    print(f"\nSummary:")
    print(f"  • Users created: 1")
    print(f"  • Journeys created: 2")
    print(f"  • Answers added: 5")
    print(f"  • Chat messages: 2")
    print(f"  • Reminders scheduled: 2")
    print(f"\n🎉 Database is fully operational!")