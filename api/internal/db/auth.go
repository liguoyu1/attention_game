package db

import (
	"context"
	"fmt"

	"github.com/jackc/pgx/v5"
)

// PlayerAuth represents auth-related player fields.
type PlayerAuth struct {
	ID           string
	Email        string
	PasswordHash string
	DisplayName  string
}

// GetPlayerByEmail looks up a player by email.
func (db *DB) GetPlayerByEmail(ctx context.Context, email string) (*PlayerAuth, error) {
	query := `SELECT id, COALESCE(email,''), COALESCE(password_hash,''), COALESCE(display_name,'') FROM players WHERE email = $1`
	row := db.Pool.QueryRow(ctx, query, email)
	var p PlayerAuth
	err := row.Scan(&p.ID, &p.Email, &p.PasswordHash, &p.DisplayName)
	if err != nil {
		if err == pgx.ErrNoRows {
			return nil, nil
		}
		return nil, fmt.Errorf("get player by email: %w", err)
	}
	return &p, nil
}

// CreatePlayerWithEmail inserts a player with email credentials.
func (db *DB) CreatePlayerWithEmail(ctx context.Context, email, passwordHash, displayName string) (*PlayerAuth, error) {
	if displayName == "" {
		// Derive from email prefix before @
		for i, c := range email {
			if c == '@' {
				displayName = email[:i]
				break
			}
		}
		if displayName == "" {
			displayName = email
		}
	}
	query := `INSERT INTO players (token, email, password_hash, display_name) VALUES (gen_random_uuid()::text, $1, $2, $3) RETURNING id, email, password_hash, display_name`
	row := db.Pool.QueryRow(ctx, query, email, passwordHash, displayName)
	var p PlayerAuth
	err := row.Scan(&p.ID, &p.Email, &p.PasswordHash, &p.DisplayName)
	if err != nil {
		return nil, fmt.Errorf("create player with email: %w", err)
	}
	return &p, nil
}

// UpdatePlayerEmail sets email and password_hash for an existing player.
func (db *DB) UpdatePlayerEmail(ctx context.Context, playerID, email, passwordHash string) error {
	query := `UPDATE players SET email = $1, password_hash = $2 WHERE id = $3`
	_, err := db.Pool.Exec(ctx, query, email, passwordHash, playerID)
	if err != nil {
		return fmt.Errorf("update player email: %w", err)
	}
	return nil
}
