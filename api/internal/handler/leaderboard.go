package handler

import (
	"encoding/json"
	"net/http"
	"sort"
	"strconv"
	"time"

	"attention-game-api/internal/db"
	"attention-game-api/internal/middleware"

	"github.com/go-chi/chi/v5"
)

var validModes = map[string]bool{
	"quickTap":     true,
	"colorClash":   true,
	"dualNBack":    true,
	"visualSearch": true,
	"focusTrack":   true,
}

// SubmitScoreRequest is the request body for POST /v1/scores.
type SubmitScoreRequest struct {
	Mode      string  `json:"mode"`
	Score     int     `json:"score"`
	Accuracy  float32 `json:"accuracy"`
	Stars     int     `json:"stars"`
	Level     int     `json:"level"`
	Signature string  `json:"signature"`
}

// SubmitScoreResponse is the response for POST /v1/scores.
type SubmitScoreResponse struct {
	ID   int64 `json:"id"`
	Rank int   `json:"rank"`
}

// LeaderboardResponse is the response for GET /v1/leaderboard/{mode}.
type LeaderboardResponse struct {
	Entries []db.LeaderboardEntry `json:"entries"`
	MyRank  *int                  `json:"myRank"`
	MyScore *int                  `json:"myScore"`
	Total   int                   `json:"total"`
}

// HandleSubmitScore saves a new score.
func (h *Handler) HandleSubmitScore(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPost {
		h.respondError(w, http.StatusMethodNotAllowed, "method not allowed")
		return
	}

	playerID, ok := middleware.GetPlayerID(r.Context())
	if !ok {
		h.respondError(w, http.StatusUnauthorized, "authentication required")
		return
	}

	var req SubmitScoreRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		h.respondError(w, http.StatusBadRequest, "invalid request body")
		return
	}

	// Validate mode
	if !validModes[req.Mode] {
		h.respondError(w, http.StatusBadRequest, "invalid mode")
		return
	}

	// Validate score
	if req.Score < 0 || req.Score > 99999 {
		h.respondError(w, http.StatusBadRequest, "score must be between 0 and 99999")
		return
	}

	// Validate accuracy
	if req.Accuracy < 0 || req.Accuracy > 1 {
		h.respondError(w, http.StatusBadRequest, "accuracy must be between 0 and 1")
		return
	}

	// Validate stars
	if req.Stars < 0 || req.Stars > 3 {
		h.respondError(w, http.StatusBadRequest, "stars must be between 0 and 3")
		return
	}

	// Validate level
	if req.Level < 1 {
		h.respondError(w, http.StatusBadRequest, "level must be at least 1")
		return
	}

	// Rate limit: 1 submission per player per mode per minute
	allowed, err := h.DB.CheckRateLimit(r.Context(), playerID, req.Mode, 1*time.Minute)
	if err != nil {
		h.respondError(w, http.StatusInternalServerError, "internal error")
		return
	}
	if !allowed {
		h.respondError(w, http.StatusTooManyRequests, "rate limited: one submission per minute")
		return
	}

	score := &db.Score{
		PlayerID:  playerID,
		Mode:      req.Mode,
		Score:     req.Score,
		Accuracy:  req.Accuracy,
		Stars:     req.Stars,
		Level:     req.Level,
		Signature: req.Signature,
	}

	id, rank, err := h.DB.InsertScore(r.Context(), score)
	if err != nil {
		h.respondError(w, http.StatusInternalServerError, "failed to save score")
		return
	}

	h.respondJSON(w, http.StatusCreated, SubmitScoreResponse{ID: id, Rank: rank})
}

// HandleGetLeaderboard returns the leaderboard for a mode.
func (h *Handler) HandleGetLeaderboard(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodGet {
		h.respondError(w, http.StatusMethodNotAllowed, "method not allowed")
		return
	}

	mode := chi.URLParam(r, "mode")
	if !validModes[mode] {
		h.respondError(w, http.StatusBadRequest, "invalid mode")
		return
	}

	limitStr := r.URL.Query().Get("limit")
	offsetStr := r.URL.Query().Get("offset")

	limit := 10
	offset := 0

	if limitStr != "" {
		if v, err := strconv.Atoi(limitStr); err == nil && v > 0 && v <= 100 {
			limit = v
		}
	}
	if offsetStr != "" {
		if v, err := strconv.Atoi(offsetStr); err == nil && v >= 0 {
			offset = v
		}
	}

	entries, total, err := h.DB.GetLeaderboard(r.Context(), mode, limit, offset)
	if err != nil {
		h.respondError(w, http.StatusInternalServerError, "failed to get leaderboard")
		return
	}

	resp := LeaderboardResponse{
		Entries: entries,
		Total:   total,
	}

	// If player is authenticated, include their rank and best score
	if playerID, ok := middleware.GetPlayerID(r.Context()); ok {
		rank, score, err := h.DB.GetPlayerRankAndScore(r.Context(), playerID, mode)
		if err == nil && score > 0 {
			resp.MyRank = &rank
			resp.MyScore = &score
		}
	}

	h.respondJSON(w, http.StatusOK, resp)
}

// getDailyMode returns the daily challenge mode and level based on date string.
// This mirrors the Flutter app's deterministic selection.
func getDailyMode(dateStr string) (mode string, level int) {
	// Simple hash of date string
	var hash int
	for _, c := range dateStr {
		hash = ((hash << 5) - hash) + int(c)
	}
	hash = hash & 0x7FFFFFFF // ensure positive

	modeKeys := make([]string, 0, len(validModes))
	for m := range validModes {
		modeKeys = append(modeKeys, m)
	}
	// Sort for determinism
	sort.Strings(modeKeys)

	mode = modeKeys[hash%len(modeKeys)]
	level = (hash % 10) + 3 // level 3-12
	return
}
