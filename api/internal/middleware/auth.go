package middleware

import (
	"context"
	"encoding/json"
	"net/http"
	"os"
	"strings"

	"attention-game-api/internal/db"

	"github.com/golang-jwt/jwt/v5"
)

type contextKey string

const playerIDKey contextKey = "player_id"

// GetPlayerID extracts the player ID from the request context.
func GetPlayerID(ctx context.Context) (string, bool) {
	id, ok := ctx.Value(playerIDKey).(string)
	return id, ok
}

func getJWTSecret() string {
	if s := os.Getenv("JWT_SECRET"); s != "" {
		return s
	}
	return "attention-forge-dev-secret"
}

// verifyJWT parses and validates a JWT, returning the player_id claim.
func verifyJWT(tokenStr string) (string, bool) {
	token, err := jwt.Parse(tokenStr, func(t *jwt.Token) (interface{}, error) {
		if _, ok := t.Method.(*jwt.SigningMethodHMAC); !ok {
			return nil, jwt.ErrSignatureInvalid
		}
		return []byte(getJWTSecret()), nil
	})
	if err != nil || !token.Valid {
		return "", false
	}
	claims, ok := token.Claims.(jwt.MapClaims)
	if !ok {
		return "", false
	}
	pid, ok := claims["player_id"].(string)
	return pid, ok
}

// resolvePlayerID attempts JWT verification first, then falls back to DB token lookup.
// Returns the player ID or empty string if neither works.
func resolvePlayerID(tokenStr string, database *db.DB) string {
	// Try JWT first
	if pid, ok := verifyJWT(tokenStr); ok && pid != "" {
		return pid
	}
	// Fallback: DB token lookup (for anonymous auth)
	player, err := database.GetPlayerByToken(context.Background(), tokenStr)
	if err != nil || player == nil {
		return ""
	}
	return player.ID
}

// AuthMiddleware validates the Bearer token and injects player_id into context.
func AuthMiddleware(database *db.DB) func(http.Handler) http.Handler {
	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			authHeader := r.Header.Get("Authorization")
			if authHeader == "" {
				writeError(w, http.StatusUnauthorized, "missing authorization header")
				return
			}

			parts := strings.SplitN(authHeader, " ", 2)
			if len(parts) != 2 || !strings.EqualFold(parts[0], "Bearer") {
				writeError(w, http.StatusUnauthorized, "invalid authorization format")
				return
			}

			token := strings.TrimSpace(parts[1])
			if token == "" {
				writeError(w, http.StatusUnauthorized, "empty token")
				return
			}

			playerID := resolvePlayerID(token, database)
			if playerID == "" {
				writeError(w, http.StatusUnauthorized, "invalid token")
				return
			}

			// Update last_seen asynchronously
			go database.UpdatePlayerLastSeen(context.Background(), playerID)

			ctx := context.WithValue(r.Context(), playerIDKey, playerID)
			next.ServeHTTP(w, r.WithContext(ctx))
		})
	}
}

// OptionalAuthMiddleware extracts player ID if a valid token is present, but does not reject unauthenticated requests.
func OptionalAuthMiddleware(database *db.DB) func(http.Handler) http.Handler {
	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			authHeader := r.Header.Get("Authorization")
			if authHeader == "" {
				next.ServeHTTP(w, r)
				return
			}

			parts := strings.SplitN(authHeader, " ", 2)
			if len(parts) != 2 || !strings.EqualFold(parts[0], "Bearer") {
				next.ServeHTTP(w, r)
				return
			}

			token := strings.TrimSpace(parts[1])
			if token == "" {
				next.ServeHTTP(w, r)
				return
			}

			playerID := resolvePlayerID(token, database)
			if playerID == "" {
				next.ServeHTTP(w, r)
				return
			}

			go database.UpdatePlayerLastSeen(context.Background(), playerID)

			ctx := context.WithValue(r.Context(), playerIDKey, playerID)
			next.ServeHTTP(w, r.WithContext(ctx))
		})
	}
}

// AuthRequired is a direct HTTP handler wrapper that rejects unauthenticated requests.
func AuthRequired(next http.HandlerFunc) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		playerID, ok := GetPlayerID(r.Context())
		if !ok || playerID == "" {
			writeError(w, http.StatusUnauthorized, "authentication required")
			return
		}
		next(w, r)
	}
}

func writeError(w http.ResponseWriter, status int, msg string) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	json.NewEncoder(w).Encode(map[string]string{"error": msg})
}
