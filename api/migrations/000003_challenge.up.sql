CREATE TABLE IF NOT EXISTS challenges (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    challenger_id   UUID REFERENCES players(id) ON DELETE CASCADE,
    challengee_id   UUID,
    mode            TEXT NOT NULL,
    level           INT NOT NULL,
    challenger_score INT NOT NULL,
    challenger_stars INT DEFAULT 0,
    challengee_score  INT,
    challengee_stars  INT,
    status          TEXT DEFAULT 'pending',
    code            TEXT UNIQUE NOT NULL,
    created_at      TIMESTAMPTZ DEFAULT NOW(),
    expires_at      TIMESTAMPTZ DEFAULT NOW() + INTERVAL '24 hours'
);

CREATE INDEX idx_challenges_code ON challenges(code);
CREATE INDEX idx_challenges_challenger ON challenges(challenger_id);
CREATE INDEX idx_challenges_challengee ON challenges(challengee_id);
