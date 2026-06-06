package db

import (
	"context"
	"time"

	"github.com/jackc/pgx/v5"
)

// WeeklyTournament represents a weekly tournament.
type WeeklyTournament struct {
	ID        int64      `json:"id"`
	WeekStart time.Time  `json:"weekStart"`
	WeekEnd   time.Time  `json:"weekEnd"`
	ThemeMode *string    `json:"themeMode,omitempty"` // nil = overall
	Status    string     `json:"status"`
	CreatedAt time.Time  `json:"createdAt"`
}

// TournamentEntry is a public entry in the tournament leaderboard.
type TournamentEntry struct {
	PlayerID string  `json:"playerId"`
	Score    int     `json:"score"`
	Accuracy float32 `json:"accuracy"`
	Stars    int     `json:"stars"`
	Rank     int     `json:"rank"`
}

// GetOrCreateCurrentTournament returns the active tournament for this week,
// creating one if none exists.
func (d *DB) GetOrCreateCurrentTournament(ctx context.Context) (*WeeklyTournament, error) {
	now := time.Now()
	weekStart := now.Truncate(24 * time.Hour)
	// Find Monday of the current week
	weekday := int(weekStart.Weekday())
	if weekday == 0 {
		weekday = 7 // Sunday → 7, move back 6 days to Monday
		weekStart = weekStart.AddDate(0, 0, -(weekday - 1))
	} else {
		weekStart = weekStart.AddDate(0, 0, -(weekday - 1))
	}
	weekEnd := weekStart.AddDate(0, 0, 7)

	// Try to get existing
	var t WeeklyTournament
	err := d.Pool.QueryRow(ctx,
		`SELECT id, week_start, week_end, theme_mode, status, created_at
		 FROM weekly_tournaments
		 WHERE week_start = $1 AND status = 'active'`,
		weekStart,
	).Scan(&t.ID, &t.WeekStart, &t.WeekEnd, &t.ThemeMode, &t.Status, &t.CreatedAt)
	if err == nil {
		return &t, nil
	}
	if err != pgx.ErrNoRows {
		return nil, err
	}

	// Create new tournament for this week
	err = d.Pool.QueryRow(ctx,
		`INSERT INTO weekly_tournaments (week_start, week_end, status)
		 VALUES ($1, $2, 'active')
		 RETURNING id, week_start, week_end, theme_mode, status, created_at`,
		weekStart, weekEnd,
	).Scan(&t.ID, &t.WeekStart, &t.WeekEnd, &t.ThemeMode, &t.Status, &t. CreatedAt)
	if err != nil {
		return nil, err
	}
	return &t, nil
}

// SubmitTournamentScore inserts or updates a player's tournament entry.
// Returns the number of entries today for the player (for rate limiting).
func (d *DB) SubmitTournamentScore(ctx context.Context, tournamentID int64, playerID string, score int, accuracy float32, stars int) (entriesToday int, err error) {
	// Check existing entry
	var existingID int64
	err = d.Pool.QueryRow(ctx,
		`SELECT id FROM tournament_entries WHERE tournament_id = $1 AND player_id = $2`,
		tournamentID, playerID,
	).Scan(&existingID)

	if err == nil {
		// Update only if new score is higher
		d.Pool.Exec(ctx,
			`UPDATE tournament_entries
			 SET score = GREATEST(score, $3),
			     accuracy = CASE WHEN $3 > score THEN $4 ELSE accuracy END,
			     stars = CASE WHEN $3 > score THEN $5 ELSE stars END,
			     entries_today = CASE WHEN last_entry_date = CURRENT_DATE THEN entries_today + 1 ELSE 1 END,
			     last_entry_date = CURRENT_DATE
			 WHERE id = $1`,
			existingID, playerID, score, accuracy, stars,
		)
	} else if err == pgx.ErrNoRows {
		// Insert new
		_, err = d.Pool.Exec(ctx,
			`INSERT INTO tournament_entries (tournament_id, player_id, score, accuracy, stars)
			 VALUES ($1, $2, $3, $4, $5)`,
			tournamentID, playerID, score, accuracy, stars,
		)
		if err != nil {
			return 0, err
		}
	} else {
		return 0, err
	}

	// Get current entries_today
	err = d.Pool.QueryRow(ctx,
		`SELECT entries_today FROM tournament_entries
		 WHERE tournament_id = $1 AND player_id = $2`,
		tournamentID, playerID,
	).Scan(&entriesToday)
	if err != nil {
		return 1, nil
	}
	return entriesToday, nil
}

// GetTournamentLeaderboard returns the leaderboard for a tournament.
func (d *DB) GetTournamentLeaderboard(ctx context.Context, tournamentID int64, limit, offset int) ([]TournamentEntry, int, error) {
	var total int
	err := d.Pool.QueryRow(ctx,
		`SELECT COUNT(*) FROM tournament_entries WHERE tournament_id = $1`,
		tournamentID,
	).Scan(&total)
	if err != nil {
		return nil, 0, err
	}

	rows, err := d.Pool.Query(ctx,
		`SELECT e.player_id, e.score, e.accuracy, e.stars,
		        ROW_NUMBER() OVER (ORDER BY e.score DESC, e.id ASC) as rank
		 FROM tournament_entries e
		 WHERE e.tournament_id = $1
		 ORDER BY e.score DESC, e.id ASC
		 LIMIT $2 OFFSET $3`,
		tournamentID, limit, offset,
	)
	if err != nil {
		return nil, 0, err
	}
	defer rows.Close()

	var entries []TournamentEntry
	for rows.Next() {
		var e TournamentEntry
		if err := rows.Scan(&e.PlayerID, &e.Score, &e.Accuracy, &e.Stars, &e.Rank); err != nil {
			return nil, 0, err
		}
		entries = append(entries, e)
	}
	if entries == nil {
		entries = []TournamentEntry{}
	}

	return entries, total, nil
}

// GetTournamentPlayerEntry returns a player's entry + rank for a tournament.
func (d *DB) GetTournamentPlayerEntry(ctx context.Context, tournamentID int64, playerID string) (*TournamentEntry, error) {
	var e TournamentEntry
	err := d.Pool.QueryRow(ctx,
		`SELECT e.player_id, e.score, e.accuracy, e.stars,
		        (SELECT COUNT(*) + 1 FROM tournament_entries e2
		         WHERE e2.tournament_id = e.tournament_id AND e2.score > e.score) as rank
		 FROM tournament_entries e
		 WHERE e.tournament_id = $1 AND e.player_id = $2`,
		tournamentID, playerID,
	).Scan(&e.PlayerID, &e.Score, &e.Accuracy, &e.Stars, &e.Rank)
	if err != nil {
		if err == pgx.ErrNoRows {
			return nil, nil
		}
		return nil, err
	}
	return &e, nil
}

// GetTournamentHistory returns past tournaments (ended).
func (d *DB) GetTournamentHistory(ctx context.Context, limit int) ([]WeeklyTournament, error) {
	rows, err := d.Pool.Query(ctx,
		`SELECT id, week_start, week_end, theme_mode, status, created_at
		 FROM weekly_tournaments
		 WHERE status = 'ended'
		 ORDER BY week_start DESC
		 LIMIT $1`,
		limit,
	)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	var tournaments []WeeklyTournament
	for rows.Next() {
		var t WeeklyTournament
		if err := rows.Scan(&t.ID, &t.WeekStart, &t.WeekEnd, &t.ThemeMode, &t.Status, &t.CreatedAt); err != nil {
			return nil, err
		}
		tournaments = append(tournaments, t)
	}
	if tournaments == nil {
		tournaments = []WeeklyTournament{}
	}
	return tournaments, nil
}
