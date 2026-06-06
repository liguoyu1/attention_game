CREATE TABLE players (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    token      TEXT UNIQUE NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    last_seen  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE scores (
    id         BIGSERIAL PRIMARY KEY,
    player_id  UUID NOT NULL REFERENCES players(id),
    mode       TEXT NOT NULL,
    score      INT NOT NULL,
    accuracy   REAL NOT NULL,
    stars      INT NOT NULL DEFAULT 0,
    level      INT NOT NULL DEFAULT 1,
    signature  TEXT NOT NULL DEFAULT '',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_scores_mode_score ON scores(mode, score DESC);
CREATE INDEX idx_scores_player ON scores(player_id);

CREATE TABLE daily_completions (
    id         BIGSERIAL PRIMARY KEY,
    player_id  UUID NOT NULL REFERENCES players(id),
    date       DATE NOT NULL,
    score      INT NOT NULL,
    stars      INT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(player_id, date)
);
