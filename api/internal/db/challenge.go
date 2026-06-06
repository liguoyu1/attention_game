package db

import (
	"context"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/google/uuid"
)

// Challenge represents a friend challenge.
type Challenge struct {
	ID              string     `json:"id"`
	ChallengerID    string     `json:"challengerId"`
	ChallengeeID    *string    `json:"challengeeId,omitempty"`
	Mode            string     `json:"mode"`
	Level           int        `json:"level"`
	ChallengerScore int        `json:"challengerScore"`
	ChallengerStars int        `json:"challengerStars"`
	ChallengeeScore *int       `json:"challengeeScore,omitempty"`
	ChallengeeStars *int       `json:"challengeeStars,omitempty"`
	Status          string     `json:"status"`
	Code            string     `json:"code"`
	CreatedAt       time.Time  `json:"createdAt"`
	ExpiresAt       time.Time  `json:"expiresAt"`
}

func (d *DB) CreateChallenge(ctx context.Context, challengerID, mode string, level, score, stars int) (*Challenge, error) {
	code := "CHL-" + uuid.New().String()[:6]
	var c Challenge
	err := d.Pool.QueryRow(ctx,
		`INSERT INTO challenges (challenger_id, mode, level, challenger_score, challenger_stars, code)
		 VALUES ($1, $2, $3, $4, $5, $6)
		 RETURNING id, challenger_id, challengee_id, mode, level, challenger_score, challenger_stars,
		           challengee_score, challengee_stars, status, code, created_at, expires_at`,
		challengerID, mode, level, score, stars, code,
	).Scan(&c.ID, &c.ChallengerID, &c.ChallengeeID, &c.Mode, &c.Level,
		&c.ChallengerScore, &c.ChallengerStars, &c.ChallengeeScore, &c.ChallengeeStars,
		&c.Status, &c.Code, &c.CreatedAt, &c.ExpiresAt)
	if err != nil {
		return nil, err
	}
	return &c, nil
}

func (d *DB) GetChallengeByCode(ctx context.Context, code string) (*Challenge, error) {
	var c Challenge
	err := d.Pool.QueryRow(ctx,
		`SELECT id, challenger_id, challengee_id, mode, level, challenger_score, challenger_stars,
		        challengee_score, challengee_stars, status, code, created_at, expires_at
		 FROM challenges WHERE code = $1`, code,
	).Scan(&c.ID, &c.ChallengerID, &c.ChallengeeID, &c.Mode, &c.Level,
		&c.ChallengerScore, &c.ChallengerStars, &c.ChallengeeScore, &c.ChallengeeStars,
		&c.Status, &c.Code, &c.CreatedAt, &c.ExpiresAt)
	if err != nil {
		if err == pgx.ErrNoRows {
			return nil, nil
		}
		return nil, err
	}
	return &c, nil
}

func (d *DB) AcceptChallenge(ctx context.Context, code, playerID string, score, stars int) error {
	_, err := d.Pool.Exec(ctx,
		`UPDATE challenges SET challengee_id = $2, challengee_score = $3, challengee_stars = $4,
		 status = 'completed' WHERE code = $1 AND status = 'pending'`,
		code, playerID, score, stars,
	)
	return err
}

func (d *DB) GetMyChallenges(ctx context.Context, playerID string) ([]Challenge, error) {
	rows, err := d.Pool.Query(ctx,
		`SELECT id, challenger_id, challengee_id, mode, level, challenger_score, challenger_stars,
		        challengee_score, challengee_stars, status, code, created_at, expires_at
		 FROM challenges
		 WHERE challenger_id = $1 OR challengee_id = $1
		 ORDER BY created_at DESC
		 LIMIT 20`,
		playerID,
	)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	var challenges []Challenge
	for rows.Next() {
		var c Challenge
		if err := rows.Scan(&c.ID, &c.ChallengerID, &c.ChallengeeID, &c.Mode, &c.Level,
			&c.ChallengerScore, &c.ChallengerStars, &c.ChallengeeScore, &c.ChallengeeStars,
			&c.Status, &c.Code, &c.CreatedAt, &c.ExpiresAt); err != nil {
			return nil, err
		}
		challenges = append(challenges, c)
	}
	if challenges == nil {
		challenges = []Challenge{}
	}
	return challenges, nil
}
