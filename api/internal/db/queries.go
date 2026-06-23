package db

import (
	"context"
	"fmt"
	"time"

	"github.com/jackc/pgx/v5"
)

// Player represents a player row.
type Player struct {
	ID        string    `json:"id"`
	Token     string    `json:"token"`
	CreatedAt time.Time `json:"createdAt"`
	LastSeen  time.Time `json:"lastSeen"`
}

// Score represents a score row.
type Score struct {
	ID        int64     `json:"id"`
	PlayerID  string    `json:"playerId"`
	Mode      string    `json:"-"`
	Score     int       `json:"score"`
	Accuracy  float32   `json:"accuracy"`
	Stars     int       `json:"stars"`
	Level     int       `json:"level"`
	Signature string    `json:"signature,omitempty"`
	CreatedAt time.Time `json:"createdAt"`
}

// LeaderboardEntry is the public representation of a score on the leaderboard.
type LeaderboardEntry struct {
	PlayerID  string    `json:"playerId"`
	Score     int       `json:"score"`
	Accuracy  float32   `json:"accuracy"`
	Stars     int       `json:"stars"`
	Level     int       `json:"level"`
	CreatedAt time.Time `json:"createdAt"`
}

// DailyCompletion represents a daily challenge completion.
type DailyCompletion struct {
	ID        int64     `json:"id"`
	PlayerID  string    `json:"playerId"`
	Date      time.Time `json:"date"`
	Score     int       `json:"score"`
	Stars     int       `json:"stars"`
	CreatedAt time.Time `json:"createdAt"`
}

// CreatePlayer inserts a new anonymous player.
func (d *DB) CreatePlayer(ctx context.Context, token string) (*Player, error) {
	row := d.Pool.QueryRow(ctx,
		`INSERT INTO players (token) VALUES ($1)
		 RETURNING id, token, created_at, last_seen`,
		token,
	)
	var p Player
	if err := row.Scan(&p.ID, &p.Token, &p.CreatedAt, &p.LastSeen); err != nil {
		return nil, err
	}
	return &p, nil
}

// GetPlayerByToken looks up a player by their auth token.
func (d *DB) GetPlayerByToken(ctx context.Context, token string) (*Player, error) {
	row := d.Pool.QueryRow(ctx,
		`SELECT id, token, created_at, last_seen FROM players WHERE token = $1`,
		token,
	)
	var p Player
	if err := row.Scan(&p.ID, &p.Token, &p.CreatedAt, &p.LastSeen); err != nil {
		if err == pgx.ErrNoRows {
			return nil, nil
		}
		return nil, err
	}
	return &p, nil
}

// UpdatePlayerLastSeen updates the last_seen timestamp for a player.
func (d *DB) UpdatePlayerLastSeen(ctx context.Context, playerID string) error {
	_, err := d.Pool.Exec(ctx,
		`UPDATE players SET last_seen = NOW() WHERE id = $1`,
		playerID,
	)
	return err
}

// InsertScore inserts a new score and returns its ID.
// It also returns the player's rank among all scores for this mode.
func (d *DB) InsertScore(ctx context.Context, s *Score) (int64, int, error) {
	tx, err := d.Pool.Begin(ctx)
	if err != nil {
		return 0, 0, err
	}
	defer tx.Rollback(ctx)

	var id int64
	err = tx.QueryRow(ctx,
		`INSERT INTO scores (player_id, mode, score, accuracy, stars, level, signature)
		 VALUES ($1, $2, $3, $4, $5, $6, $7)
		 RETURNING id`,
		s.PlayerID, s.Mode, s.Score, s.Accuracy, s.Stars, s.Level, s.Signature,
	).Scan(&id)
	if err != nil {
		return 0, 0, err
	}

	// Compute rank: count scores with higher score in this mode
	var rank int
	err = tx.QueryRow(ctx,
		`SELECT COUNT(*) + 1 FROM scores WHERE mode = $1 AND score > $2`,
		s.Mode, s.Score,
	).Scan(&rank)
	if err != nil {
		return 0, 0, err
	}

	if err := tx.Commit(ctx); err != nil {
		return 0, 0, err
	}

	return id, rank, nil
}

// GetLeaderboard returns the top scores for a given mode with pagination.
func (d *DB) GetLeaderboard(ctx context.Context, mode string, limit, offset int) ([]LeaderboardEntry, int, error) {
	var total int
	err := d.Pool.QueryRow(ctx,
		`SELECT COUNT(*) FROM scores WHERE mode = $1`, mode,
	).Scan(&total)
	if err != nil {
		return nil, 0, err
	}

	rows, err := d.Pool.Query(ctx,
		`SELECT s.player_id, s.score, s.accuracy, s.stars, s.level, s.created_at
		 FROM scores s
		 WHERE s.mode = $1
		 ORDER BY s.score DESC, s.id ASC
		 LIMIT $2 OFFSET $3`,
		mode, limit, offset,
	)
	if err != nil {
		return nil, 0, err
	}
	defer rows.Close()

	var entries []LeaderboardEntry
	for rows.Next() {
		var e LeaderboardEntry
		if err := rows.Scan(&e.PlayerID, &e.Score, &e.Accuracy, &e.Stars, &e.Level, &e.CreatedAt); err != nil {
			return nil, 0, err
		}
		entries = append(entries, e)
	}
	if entries == nil {
		entries = []LeaderboardEntry{}
	}

	return entries, total, nil
}

// GetPlayerRankAndScore returns the rank and highest score for a player in a mode.
func (d *DB) GetPlayerRankAndScore(ctx context.Context, playerID, mode string) (rank int, score int, err error) {
	// Get player's best score
	err = d.Pool.QueryRow(ctx,
		`SELECT score FROM scores WHERE player_id = $1 AND mode = $2 ORDER BY score DESC LIMIT 1`,
		playerID, mode,
	).Scan(&score)
	if err != nil {
		if err == pgx.ErrNoRows {
			return 0, 0, nil
		}
		return 0, 0, err
	}

	// Compute rank
	err = d.Pool.QueryRow(ctx,
		`SELECT COUNT(*) + 1 FROM scores WHERE mode = $1 AND score > $2`,
		mode, score,
	).Scan(&rank)
	if err != nil {
		return 0, 0, err
	}

	return rank, score, nil
}

// GetDailyCompletion returns today's completion for a player.
func (d *DB) GetDailyCompletion(ctx context.Context, playerID string, date time.Time) (*DailyCompletion, error) {
	row := d.Pool.QueryRow(ctx,
		`SELECT id, player_id, date, score, stars, created_at
		 FROM daily_completions
		 WHERE player_id = $1 AND date = $2`,
		playerID, date,
	)
	var dc DailyCompletion
	if err := row.Scan(&dc.ID, &dc.PlayerID, &dc.Date, &dc.Score, &dc.Stars, &dc.CreatedAt); err != nil {
		if err == pgx.ErrNoRows {
			return nil, nil
		}
		return nil, err
	}
	return &dc, nil
}

// InsertDailyCompletion inserts a daily challenge completion.
func (d *DB) InsertDailyCompletion(ctx context.Context, playerID string, date time.Time, score, stars int) error {
	_, err := d.Pool.Exec(ctx,
		`INSERT INTO daily_completions (player_id, date, score, stars)
		 VALUES ($1, $2, $3, $4)
		 ON CONFLICT (player_id, date) DO NOTHING`,
		playerID, date, score, stars,
	)
	return err
}

// DeletePlayer permanently removes a player and all their data.
func (d *DB) DeletePlayer(ctx context.Context, playerID string) error {
	tx, err := d.Pool.Begin(ctx)
	if err != nil {
		return fmt.Errorf("delete player begin tx: %w", err)
	}
	defer tx.Rollback(ctx)

	tables := []string{
		"scores", "daily_completions", "challenges",
		"tournament_entries", "subscriptions", "stripe_checkout_sessions",
	}
	for _, t := range tables {
		if _, err := tx.Exec(ctx, "DELETE FROM "+t+" WHERE player_id = $1", playerID); err != nil {
			return fmt.Errorf("delete from %s: %w", t, err)
		}
	}
	if _, err := tx.Exec(ctx, "DELETE FROM players WHERE id = $1", playerID); err != nil {
		return fmt.Errorf("delete player: %w", err)
	}
	if err := tx.Commit(ctx); err != nil {
		return fmt.Errorf("delete player commit tx: %w", err)
	}
	return nil
}

// CheckRateLimit returns true if the player can submit for this mode.
func (d *DB) CheckRateLimit(ctx context.Context, playerID, mode string, window time.Duration) (bool, error) {
	var count int
	err := d.Pool.QueryRow(ctx,
		`SELECT COUNT(*) FROM scores
		 WHERE player_id = $1 AND mode = $2 AND created_at > NOW() - $3::interval`,
		playerID, mode, window.String(),
	).Scan(&count)
	if err != nil {
		return false, err
	}
	return count == 0, nil
}
