CREATE TABLE analytics_events (
    id         BIGSERIAL PRIMARY KEY,
    player_id  UUID REFERENCES players(id),
    session_id TEXT NOT NULL DEFAULT '',
    event_type TEXT NOT NULL,
    payload    JSONB NOT NULL DEFAULT '{}',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_analytics_events_created ON analytics_events(created_at DESC);
CREATE INDEX idx_analytics_events_type ON analytics_events(event_type);
