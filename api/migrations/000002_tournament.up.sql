CREATE TABLE IF NOT EXISTS weekly_tournaments (
    id          BIGSERIAL PRIMARY KEY,
    week_start  DATE NOT NULL,
    week_end    DATE NOT NULL,
    theme_mode  TEXT,                      -- optional: specific mode, NULL = overall
    status      TEXT DEFAULT 'active',     -- active / ended
    created_at  TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS tournament_entries (
    id              BIGSERIAL PRIMARY KEY,
    tournament_id   BIGINT REFERENCES weekly_tournaments(id) ON DELETE CASCADE,
    player_id       UUID REFERENCES players(id) ON DELETE CASCADE,
    score           INT NOT NULL,
    accuracy        REAL,
    stars           INT,
    entries_today   INT DEFAULT 1,
    last_entry_date DATE DEFAULT CURRENT_DATE,
    created_at      TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(tournament_id, player_id)
);

CREATE INDEX idx_tournament_entries_score ON tournament_entries(tournament_id, score DESC);
CREATE INDEX idx_tournament_entries_player ON tournament_entries(player_id);
