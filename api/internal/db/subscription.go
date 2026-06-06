package db

import (
	"context"
	"time"

	"github.com/jackc/pgx/v5"
)

type Subscription struct {
	ID                     string     `json:"id"`
	PlayerID               string     `json:"playerId"`
	Provider               string     `json:"provider"`
	ProviderSubscriptionID string     `json:"providerSubscriptionId"`
	Status                 string     `json:"status"`
	CurrentPeriodStart     time.Time  `json:"currentPeriodStart"`
	CurrentPeriodEnd       time.Time  `json:"currentPeriodEnd"`
	CanceledAt             *time.Time `json:"canceledAt,omitempty"`
	CreatedAt              time.Time  `json:"createdAt"`
	UpdatedAt              time.Time  `json:"updatedAt"`
}

type StripeCheckoutSession struct {
	ID        string    `json:"id"`
	PlayerID  string    `json:"playerId"`
	SessionID string    `json:"sessionId"`
	Mode      string    `json:"mode"`
	Status    string    `json:"status"`
	CreatedAt time.Time `json:"createdAt"`
}

// GetActiveSubscription returns the player's currently active subscription.
func (d *DB) GetActiveSubscription(ctx context.Context, playerID string) (*Subscription, error) {
	var s Subscription
	err := d.Pool.QueryRow(ctx,
		`SELECT id, player_id, provider, provider_subscription_id, status,
		        current_period_start, current_period_end, canceled_at, created_at, updated_at
		 FROM subscriptions
		 WHERE player_id = $1 AND status = 'active' AND current_period_end > NOW()
		 ORDER BY current_period_end DESC
		 LIMIT 1`,
		playerID,
	).Scan(&s.ID, &s.PlayerID, &s.Provider, &s.ProviderSubscriptionID, &s.Status,
		&s.CurrentPeriodStart, &s.CurrentPeriodEnd, &s.CanceledAt, &s.CreatedAt, &s.UpdatedAt)
	if err != nil {
		if err == pgx.ErrNoRows {
			return nil, nil
		}
		return nil, err
	}
	return &s, nil
}

// UpsertSubscription inserts or updates a subscription by provider_subscription_id.
func (d *DB) UpsertSubscription(ctx context.Context, sub Subscription) error {
	_, err := d.Pool.Exec(ctx,
		`INSERT INTO subscriptions (player_id, provider, provider_subscription_id, status,
		                            current_period_start, current_period_end)
		 VALUES ($1, $2, $3, $4, $5, $6)
		 ON CONFLICT (provider_subscription_id)
		 DO UPDATE SET status = $4, current_period_start = $5, current_period_end = $6,
		               updated_at = NOW()`,
		sub.PlayerID, sub.Provider, sub.ProviderSubscriptionID, sub.Status,
		sub.CurrentPeriodStart, sub.CurrentPeriodEnd,
	)
	return err
}

// CancelSubscription marks a subscription as canceled.
func (d *DB) CancelSubscription(ctx context.Context, providerSubscriptionID string) error {
	_, err := d.Pool.Exec(ctx,
		`UPDATE subscriptions SET status = 'canceled', canceled_at = NOW(), updated_at = NOW()
		 WHERE provider_subscription_id = $1`,
		providerSubscriptionID,
	)
	return err
}

// GetCheckoutSessionBySessionID retrieves a checkout session by Stripe session ID.
func (d *DB) GetCheckoutSessionBySessionID(ctx context.Context, sessionID string) (*StripeCheckoutSession, error) {
	var s StripeCheckoutSession
	err := d.Pool.QueryRow(ctx,
		`SELECT id, player_id, session_id, mode, status, created_at
		 FROM stripe_checkout_sessions WHERE session_id = $1`,
		sessionID,
	).Scan(&s.ID, &s.PlayerID, &s.SessionID, &s.Mode, &s.Status, &s.CreatedAt)
	if err != nil {
		if err == pgx.ErrNoRows {
			return nil, nil
		}
		return nil, err
	}
	return &s, nil
}

// CreateCheckoutSession records a Stripe checkout session.
func (d *DB) CreateCheckoutSession(ctx context.Context, playerID, sessionID string) error {
	_, err := d.Pool.Exec(ctx,
		`INSERT INTO stripe_checkout_sessions (player_id, session_id) VALUES ($1, $2)`,
		playerID, sessionID,
	)
	return err
}

// UpdateCheckoutSessionStatus updates a checkout session's status.
func (d *DB) UpdateCheckoutSessionStatus(ctx context.Context, sessionID, status string) error {
	_, err := d.Pool.Exec(ctx,
		`UPDATE stripe_checkout_sessions SET status = $2 WHERE session_id = $1`,
		sessionID, status,
	)
	return err
}
