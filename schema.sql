-- ==============================================================================
DROP TABLE IF EXISTS applications CASCADE;
-- 1. TẠO BẢNG
-- ==============================================================================
CREATE TABLE IF NOT EXISTS applications (
    id              UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    input_data      JSONB NOT NULL,
    churn_score     FLOAT NOT NULL,
    will_churn      BOOLEAN NOT NULL,
    risk_level      TEXT NOT NULL,
    recommendation  TEXT NOT NULL,
    created_at      TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    updated_at      TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

-- ==============================================================================
-- 2. IDempotent migrations for prediction monitoring
ALTER TABLE applications ADD COLUMN IF NOT EXISTS model_version TEXT;
ALTER TABLE applications ADD COLUMN IF NOT EXISTS threshold_used FLOAT;
ALTER TABLE applications ADD COLUMN IF NOT EXISTS actual_will_churn BOOLEAN;
ALTER TABLE applications ADD COLUMN IF NOT EXISTS outcome_recorded_at TIMESTAMPTZ;

-- 2. TẠO INDEX (Tối ưu hóa truy vấn)
-- ==============================================================================
CREATE INDEX IF NOT EXISTS idx_applications_created_at
    ON applications (created_at DESC);

CREATE INDEX IF NOT EXISTS idx_applications_will_churn
    ON applications (will_churn);

CREATE INDEX IF NOT EXISTS idx_applications_risk_level
    ON applications (risk_level);

-- ==============================================================================
-- 3. TẠO FUNCTION & TRIGGER (Tự động cập nhật updated_at)
-- ==============================================================================
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_applications_updated_at
    BEFORE UPDATE ON applications
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- ==============================================================================
-- 4. BẢO MẬT: backend only
ALTER TABLE applications ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Enable full access for all (public)" ON applications;
REVOKE ALL ON applications FROM anon;
REVOKE ALL ON applications FROM authenticated;

-- Supabase service_role bypasses RLS and is used only by the backend.
