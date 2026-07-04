package db

import (
	"context"
	"encoding/json"

	"github.com/jackc/pgx/v5"
)

// InsertAnalyticsEvents batch-inserts multiple events.
// Each event map is stored as a JSONB row with its extracted type.
func (d *DB) InsertAnalyticsEvents(ctx context.Context, playerID string, sessionID string, events []map[string]interface{}) error {
	batch := &pgx.Batch{}
	for _, event := range events {
		eventType, _ := event["type"].(string)
		if eventType == "" {
			eventType = "unknown"
		}
		payload, err := json.Marshal(event)
		if err != nil {
			payload = []byte("{}")
		}
		batch.Queue(
			`INSERT INTO analytics_events (player_id, session_id, event_type, payload) VALUES ($1, $2, $3, $4)`,
			playerID, sessionID, eventType, string(payload),
		)
	}

	br := d.Pool.SendBatch(ctx, batch)
	defer br.Close()

	_, err := br.Exec()
	return err
}

// InsertAnalyticsError inserts a single error report.
func (d *DB) InsertAnalyticsError(ctx context.Context, playerID string, sessionID string, errorStr string, stack string) error {
	payload := map[string]string{"error": errorStr, "stack": stack}
	payloadJSON, err := json.Marshal(payload)
	if err != nil {
		payloadJSON = []byte("{}")
	}
	_, err = d.Pool.Exec(ctx,
		`INSERT INTO analytics_events (player_id, session_id, event_type, payload) VALUES ($1, $2, 'error', $3)`,
		playerID, sessionID, string(payloadJSON),
	)
	return err
}
