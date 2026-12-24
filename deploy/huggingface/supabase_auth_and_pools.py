"""
deploy/huggingface/supabase_auth_and_pools.py

Drop-in FastAPI router for:
  1. Verifying Supabase Auth JWTs on every protected endpoint
  2. Anonymous Muhasabah Pool lookup & submission (never exposes raw rows)
  3. Authenticated account deletion

Required HF Space Secrets (env vars):
  - SUPABASE_URL          (e.g. https://jjnbusmjsgjyjgomhuij.supabase.co)
  - SUPABASE_SERVICE_KEY  (service_role key — NEVER put in Flutter!)
  - SUPABASE_JWT_SECRET   (Supabase -> Settings -> API -> JWT Secret; optional
                           if verifying via /auth/v1/user)
"""

import os
from typing import Dict, Any
import httpx
from fastapi import APIRouter, Header, HTTPException
from pydantic import BaseModel

router = APIRouter()

SUPABASE_URL = os.getenv("SUPABASE_URL", "").rstrip("/")
SUPABASE_SERVICE_KEY = os.getenv("SUPABASE_SERVICE_KEY", "")


def _service_headers() -> Dict[str, str]:
    if not SUPABASE_URL or not SUPABASE_SERVICE_KEY:
        raise HTTPException(
            status_code=500,
            detail="Backend missing SUPABASE_URL or SUPABASE_SERVICE_KEY",
        )
    return {
        "apikey": SUPABASE_SERVICE_KEY,
        "Authorization": f"Bearer {SUPABASE_SERVICE_KEY}",
        "Content-Type": "application/json",
    }


async def verify_supabase_token(authorization: str | None) -> Dict[str, Any]:
    """
    Verifies the Supabase access token via Supabase Auth (/auth/v1/user).
    Returns the verified user dict containing `id` (UUID).
    """
    if not authorization or not authorization.startswith("Bearer "):
        raise HTTPException(status_code=401, detail="Missing Bearer token")
    token = authorization.removeprefix("Bearer ").strip()
    if not token:
        raise HTTPException(status_code=401, detail="Empty Bearer token")

    async with httpx.AsyncClient(timeout=10) as client:
        res = await client.get(
            f"{SUPABASE_URL}/auth/v1/user",
            headers={
                "apikey": SUPABASE_SERVICE_KEY,
                "Authorization": f"Bearer {token}",
            },
        )
    if res.status_code != 200:
        raise HTTPException(status_code=401, detail="Invalid or expired token")
    return res.json()


class PoolSubmissionBody(BaseModel):
    answers: Dict[str, int]


@router.get("/pool/{share_token}")
async def get_public_pool(share_token: str):
    """Returns ONLY non-private pool metadata for the anonymous web form."""
    async with httpx.AsyncClient(timeout=10) as client:
        res = await client.get(
            f"{SUPABASE_URL}/rest/v1/pools",
            params={
                "share_token": f"eq.{share_token}",
                "select": "category,question_ids,question_texts,min_threshold",
            },
            headers=_service_headers(),
        )
    if res.status_code != 200:
        raise HTTPException(status_code=502, detail="Could not load pool")
    rows = res.json()
    if not rows:
        raise HTTPException(status_code=404, detail="Pool not found")
    return rows[0]


@router.post("/pool/{share_token}/submit")
async def submit_anonymous_feedback(share_token: str, body: PoolSubmissionBody):
    """
    Validates ratings (1-5) and stores an anonymous submission in pool_submissions.
    Strips any identity — no respondent ID is ever stored.
    """
    clean_answers: Dict[str, int] = {}
    for k, v in body.answers.items():
        if not (1 <= int(v) <= 5):
            raise HTTPException(status_code=400, detail="Ratings must be 1..5")
        clean_answers[str(k)] = int(v)

    if not clean_answers:
        raise HTTPException(status_code=400, detail="No answers provided")

    async with httpx.AsyncClient(timeout=10) as client:
        pool_res = await client.get(
            f"{SUPABASE_URL}/rest/v1/pools",
            params={
                "share_token": f"eq.{share_token}",
                "select": "id,response_count",
            },
            headers=_service_headers(),
        )
        rows = pool_res.json() if pool_res.status_code == 200 else []
        if not rows:
            raise HTTPException(status_code=404, detail="Pool not found")

        pool_id = rows[0]["id"]
        new_count = int(rows[0].get("response_count", 0)) + 1

        ins_res = await client.post(
            f"{SUPABASE_URL}/rest/v1/pool_submissions",
            headers=_service_headers(),
            json={"pool_id": pool_id, "answers": clean_answers},
        )
        if ins_res.status_code not in (200, 201):
            raise HTTPException(status_code=502, detail="Could not save feedback")

        await client.patch(
            f"{SUPABASE_URL}/rest/v1/pools",
            params={"id": f"eq.{pool_id}"},
            headers=_service_headers(),
            json={"response_count": new_count},
        )

    return {"ok": True, "message": "Thank you for your anonymous feedback."}


@router.delete("/account")
async def delete_account(authorization: str | None = Header(default=None)):
    """Deletes the authenticated user's Supabase Auth account (cascades all rows)."""
    user = await verify_supabase_token(authorization)
    uid = user["id"]

    async with httpx.AsyncClient(timeout=10) as client:
        res = await client.delete(
            f"{SUPABASE_URL}/auth/v1/admin/users/{uid}",
            headers=_service_headers(),
        )
    if res.status_code not in (200, 204):
        raise HTTPException(status_code=502, detail="Account deletion failed")
    return {"deleted": True}
