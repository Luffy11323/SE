-- ============================================================
-- SUPABASE SCHEMA — Self Evaluator (100% Supabase-Only)
-- ============================================================
-- Run this entire file in: Supabase Dashboard -> SQL Editor -> Run
--
-- Security guarantees:
--   - Strict RLS enabled on ALL tables.
--   - Users can ONLY read/write their own rows (auth.uid()).
--   - pool_submissions is LOCKED from all client reads/writes:
--       inserts go ONLY through the backend (SUPABASE_SERVICE_KEY).
--   - Owners see ONLY aggregates via get_pool_aggregates() after
--       response_count >= min_threshold. Raw rows/comments are never returned.
-- ============================================================

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ─── PROFILES (replaces Firestore users collection) ───────────────────────────
CREATE TABLE IF NOT EXISTS profiles (
    id                          UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    display_name                TEXT,
    email                       TEXT,
    gender                      TEXT,
    age_group                   TEXT,
    marital_status              TEXT,
    streak_days                 INT NOT NULL DEFAULT 0,
    reminder_hour               INT,
    reminder_minute             INT,
    religious_reminders_enabled BOOLEAN NOT NULL DEFAULT TRUE,
    friday_quiet_pause          BOOLEAN NOT NULL DEFAULT TRUE,
    incognito_mode              BOOLEAN NOT NULL DEFAULT FALSE,
    last_reflection_date        TIMESTAMPTZ,
    profile_completed           BOOLEAN NOT NULL DEFAULT FALSE,
    created_at                  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at                  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ─── JOURNEYS & MCQ ───────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS journeys (
    id                      UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id                 UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    category                TEXT NOT NULL,
    status                  TEXT NOT NULL DEFAULT 'active',
    pending_questions       JSONB,
    cumulative_summary      JSONB,
    main_loopholes          TEXT[],
    overall_avg_score       FLOAT,
    journey_notes           TEXT,
    spiritual_journey_stage TEXT DEFAULT 'exploring',
    is_completed            BOOLEAN DEFAULT FALSE,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    last_active_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (user_id, category)
);

CREATE TABLE IF NOT EXISTS mcq_answers (
    id            UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    journey_id    UUID NOT NULL REFERENCES journeys(id) ON DELETE CASCADE,
    user_id       UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    question_text TEXT NOT NULL,
    answer_text   TEXT NOT NULL,
    score         INT NOT NULL CHECK (score BETWEEN 1 AND 5),
    batch_number  BIGINT,
    answered_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ─── CHAT HISTORY ─────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS chat_history (
    id               UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id          UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    message_type     TEXT NOT NULL CHECK (message_type IN ('user', 'bot')),
    content          TEXT NOT NULL,
    category_context TEXT,
    happened_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ─── REFLECTIONS (replaces Firestore reflections collection) ──────────────────
CREATE TABLE IF NOT EXISTS reflections (
    id           UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id      UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    category     TEXT,
    answers      JSONB NOT NULL DEFAULT '{}'::jsonb,
    summary      JSONB,
    started_at   TIMESTAMPTZ,
    completed_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS journey_progress (
    id           UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id      UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    category     TEXT NOT NULL,
    current_step INT DEFAULT 0,
    total_steps  INT DEFAULT 12,
    state        JSONB,
    updated_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (user_id, category)
);

CREATE TABLE IF NOT EXISTS journey_history (
    id           UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id      UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    category     TEXT NOT NULL,
    summary      TEXT,
    avg_score    FLOAT,
    completed_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS reflection_drafts (
    id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id    UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    category   TEXT,
    answers    JSONB,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ─── REMINDERS ────────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS reminders (
    id            UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id       UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    journey_id    UUID REFERENCES journeys(id) ON DELETE SET NULL,
    scheduled_for TIMESTAMPTZ NOT NULL,
    type          TEXT NOT NULL,
    status        TEXT NOT NULL DEFAULT 'pending',
    created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ─── ENGINE 3: MUHASABAH POOLS (privacy-first) ────────────────────────────────
CREATE TABLE IF NOT EXISTS pools (
    id             UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    owner_id       UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    category       TEXT NOT NULL,
    share_token    TEXT NOT NULL UNIQUE,
    question_ids   TEXT[] NOT NULL DEFAULT '{}',
    question_texts JSONB NOT NULL DEFAULT '{}'::jsonb,
    min_threshold  INT NOT NULL DEFAULT 5 CHECK (min_threshold >= 3),
    response_count INT NOT NULL DEFAULT 0,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Raw anonymous submissions — NO client access at all.
-- Backend inserts using SUPABASE_SERVICE_KEY; NO respondent user_id stored.
CREATE TABLE IF NOT EXISTS pool_submissions (
    id            UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    pool_id       UUID NOT NULL REFERENCES pools(id) ON DELETE CASCADE,
    answers       JSONB NOT NULL, -- { "question_id": 1..5 }
    submitted_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ─── SAFETY REPORTS (Play Store AI-chat requirement) ──────────────────────────
CREATE TABLE IF NOT EXISTS content_reports (
    id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id    UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    source     TEXT NOT NULL,
    category   TEXT,
    content    TEXT NOT NULL,
    status     TEXT NOT NULL DEFAULT 'open',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ─── INDEXES ──────────────────────────────────────────────────────────────────
CREATE INDEX IF NOT EXISTS idx_journeys_user_category ON journeys (user_id, category);
CREATE INDEX IF NOT EXISTS idx_mcq_answers_journey ON mcq_answers (journey_id, answered_at DESC);
CREATE INDEX IF NOT EXISTS idx_chat_history_user ON chat_history (user_id, happened_at ASC);
CREATE INDEX IF NOT EXISTS idx_reflections_user ON reflections (user_id, completed_at DESC);
CREATE INDEX IF NOT EXISTS idx_pools_owner ON pools (owner_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_pool_submissions_pool ON pool_submissions (pool_id);

-- ─── ROW LEVEL SECURITY (RLS) ─────────────────────────────────────────────────
ALTER TABLE profiles          ENABLE ROW LEVEL SECURITY;
ALTER TABLE journeys          ENABLE ROW LEVEL SECURITY;
ALTER TABLE mcq_answers       ENABLE ROW LEVEL SECURITY;
ALTER TABLE chat_history      ENABLE ROW LEVEL SECURITY;
ALTER TABLE reflections       ENABLE ROW LEVEL SECURITY;
ALTER TABLE journey_progress  ENABLE ROW LEVEL SECURITY;
ALTER TABLE journey_history   ENABLE ROW LEVEL SECURITY;
ALTER TABLE reflection_drafts ENABLE ROW LEVEL SECURITY;
ALTER TABLE reminders         ENABLE ROW LEVEL SECURITY;
ALTER TABLE pools             ENABLE ROW LEVEL SECURITY;
ALTER TABLE pool_submissions  ENABLE ROW LEVEL SECURITY;
ALTER TABLE content_reports   ENABLE ROW LEVEL SECURITY;

-- profiles
DROP POLICY IF EXISTS "Users manage own profile" ON profiles;
CREATE POLICY "Users manage own profile"
    ON profiles FOR ALL
    USING (id = auth.uid())
    WITH CHECK (id = auth.uid());

-- journeys
DROP POLICY IF EXISTS "Users manage own journeys" ON journeys;
CREATE POLICY "Users manage own journeys"
    ON journeys FOR ALL
    USING (user_id = auth.uid())
    WITH CHECK (user_id = auth.uid());

-- mcq_answers
DROP POLICY IF EXISTS "Users manage own mcq answers" ON mcq_answers;
CREATE POLICY "Users manage own mcq answers"
    ON mcq_answers FOR ALL
    USING (user_id = auth.uid())
    WITH CHECK (user_id = auth.uid());

-- chat_history
DROP POLICY IF EXISTS "Users manage own chat history" ON chat_history;
CREATE POLICY "Users manage own chat history"
    ON chat_history FOR ALL
    USING (user_id = auth.uid())
    WITH CHECK (user_id = auth.uid());

-- reflections
DROP POLICY IF EXISTS "Users manage own reflections" ON reflections;
CREATE POLICY "Users manage own reflections"
    ON reflections FOR ALL
    USING (user_id = auth.uid())
    WITH CHECK (user_id = auth.uid());

-- journey_progress
DROP POLICY IF EXISTS "Users manage own journey progress" ON journey_progress;
CREATE POLICY "Users manage own journey progress"
    ON journey_progress FOR ALL
    USING (user_id = auth.uid())
    WITH CHECK (user_id = auth.uid());

-- journey_history
DROP POLICY IF EXISTS "Users manage own journey history" ON journey_history;
CREATE POLICY "Users manage own journey history"
    ON journey_history FOR ALL
    USING (user_id = auth.uid())
    WITH CHECK (user_id = auth.uid());

-- reflection_drafts
DROP POLICY IF EXISTS "Users manage own drafts" ON reflection_drafts;
CREATE POLICY "Users manage own drafts"
    ON reflection_drafts FOR ALL
    USING (user_id = auth.uid())
    WITH CHECK (user_id = auth.uid());

-- reminders
DROP POLICY IF EXISTS "Users manage own reminders" ON reminders;
CREATE POLICY "Users manage own reminders"
    ON reminders FOR ALL
    USING (user_id = auth.uid())
    WITH CHECK (user_id = auth.uid());

-- pools (owners only)
DROP POLICY IF EXISTS "Owners manage own pools" ON pools;
CREATE POLICY "Owners manage own pools"
    ON pools FOR ALL
    USING (owner_id = auth.uid())
    WITH CHECK (owner_id = auth.uid());

-- pool_submissions: ZERO client access (backend service_role only)
DROP POLICY IF EXISTS "Deny all client access to submissions" ON pool_submissions;
CREATE POLICY "Deny all client access to submissions"
    ON pool_submissions FOR ALL
    USING (false)
    WITH CHECK (false);

-- content_reports: insert-only for signed-in users
DROP POLICY IF EXISTS "Users insert content reports" ON content_reports;
CREATE POLICY "Users insert content reports"
    ON content_reports FOR INSERT
    WITH CHECK (auth.uid() IS NOT NULL AND (user_id IS NULL OR user_id = auth.uid()));

-- ─── SERVER-SIDE AGGREGATE RPC (never returns raw rows) ───────────────────────
CREATE OR REPLACE FUNCTION get_pool_aggregates(p_pool_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_pool       pools%ROWTYPE;
    v_count      INT;
    v_averages   JSONB := '{}'::jsonb;
BEGIN
    SELECT * INTO v_pool FROM pools WHERE id = p_pool_id;
    IF NOT FOUND OR v_pool.owner_id <> auth.uid() THEN
        RAISE EXCEPTION 'Forbidden';
    END IF;

    SELECT COUNT(*)::INT INTO v_count
    FROM pool_submissions
    WHERE pool_id = p_pool_id;

    IF v_count < v_pool.min_threshold THEN
        RETURN jsonb_build_object(
            'pool_id', v_pool.id,
            'category', v_pool.category,
            'response_count', v_count,
            'min_threshold', v_pool.min_threshold,
            'is_unlocked', false,
            'averages', '{}'::jsonb
        );
    END IF;

    SELECT COALESCE(jsonb_object_agg(k, round(avg_val::numeric, 2)), '{}'::jsonb)
    INTO v_averages
    FROM (
        SELECT kv.key AS k, AVG((kv.value)::numeric) AS avg_val
        FROM pool_submissions ps,
             LATERAL jsonb_each_text(ps.answers) AS kv(key, value)
        WHERE ps.pool_id = p_pool_id
          AND kv.value ~ '^[1-5](\.[0-9]+)?$'
        GROUP BY kv.key
    ) sub;

    RETURN jsonb_build_object(
        'pool_id', v_pool.id,
        'category', v_pool.category,
        'response_count', v_count,
        'min_threshold', v_pool.min_threshold,
        'is_unlocked', true,
        'averages', v_averages
    );
END;
$$;

REVOKE ALL ON FUNCTION get_pool_aggregates(UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION get_pool_aggregates(UUID) TO authenticated;
