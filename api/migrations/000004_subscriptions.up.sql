CREATE TABLE subscriptions (
    id                        UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    player_id                 UUID NOT NULL REFERENCES players(id) ON DELETE CASCADE,
    provider                  TEXT NOT NULL,
    provider_subscription_id  TEXT UNIQUE NOT NULL,
    status                    TEXT NOT NULL DEFAULT 'active',
    current_period_start      TIMESTAMPTZ NOT NULL,
    current_period_end        TIMESTAMPTZ NOT NULL,
    canceled_at               TIMESTAMPTZ,
    created_at                TIMESTAMPTZ DEFAULT NOW(),
    updated_at                TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_sub_player ON subscriptions(player_id);
CREATE INDEX idx_sub_provider ON subscriptions(provider, provider_subscription_id);

CREATE TABLE stripe_checkout_sessions (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    player_id       UUID NOT NULL REFERENCES players(id) ON DELETE CASCADE,
    session_id      TEXT UNIQUE NOT NULL,
    mode            TEXT NOT NULL DEFAULT 'subscription',
    status          TEXT NOT NULL DEFAULT 'pending',
    created_at      TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_stripe_sessions_player ON stripe_checkout_sessions(player_id);
