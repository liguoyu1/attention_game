package handler

import (
	"encoding/json"
	"net/http"
	"time"

	"attention-game-api/internal/middleware"
)

// DailyResponse is the response for GET /v1/daily.
type DailyResponse struct {
	Mode      string `json:"mode"`
	Level     int    `json:"level"`
	Completed bool   `json:"completed"`
	MyScore   *int   `json:"myScore"`
	MyStars   *int   `json:"myStars"`
}

// DailyCompleteRequest is the request body for POST /v1/daily/complete.
type DailyCompleteRequest struct {
	Score int `json:"score"`
	Stars int `json:"stars"`
}

// DailyCompleteResponse is the response for POST /v1/daily/complete.
type DailyCompleteResponse struct {
	Ok bool `json:"ok"`
}

// HandleGetDaily returns today's daily challenge info.
func (h *Handler) HandleGetDaily(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodGet {
		h.respondError(w, http.StatusMethodNotAllowed, "method not allowed")
		return
	}

	playerID, ok := middleware.GetPlayerID(r.Context())
	if !ok {
		h.respondError(w, http.StatusUnauthorized, "authentication required")
		return
	}

	now := time.Now().UTC()
	dateStr := now.Format("2006-01-02")
	date, _ := time.Parse("2006-01-02", dateStr)

	mode, level := getDailyMode(dateStr)

	resp := DailyResponse{
		Mode:      mode,
		Level:     level,
		Completed: false,
	}

	completion, err := h.DB.GetDailyCompletion(r.Context(), playerID, date)
	if err != nil {
		h.respondError(w, http.StatusInternalServerError, "internal error")
		return
	}
	if completion != nil {
		resp.Completed = true
		resp.MyScore = &completion.Score
		resp.MyStars = &completion.Stars
	}

	h.respondJSON(w, http.StatusOK, resp)
}

// HandleDailyComplete marks today's daily challenge as completed.
func (h *Handler) HandleDailyComplete(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPost {
		h.respondError(w, http.StatusMethodNotAllowed, "method not allowed")
		return
	}

	playerID, ok := middleware.GetPlayerID(r.Context())
	if !ok {
		h.respondError(w, http.StatusUnauthorized, "authentication required")
		return
	}

	var req DailyCompleteRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		h.respondError(w, http.StatusBadRequest, "invalid request body")
		return
	}

	if req.Score < 0 || req.Score > 99999 {
		h.respondError(w, http.StatusBadRequest, "invalid score")
		return
	}
	if req.Stars < 0 || req.Stars > 3 {
		h.respondError(w, http.StatusBadRequest, "invalid stars")
		return
	}

	now := time.Now().UTC()
	date, _ := time.Parse("2006-01-02", now.Format("2006-01-02"))

	if err := h.DB.InsertDailyCompletion(r.Context(), playerID, date, req.Score, req.Stars); err != nil {
		h.respondError(w, http.StatusInternalServerError, "failed to save daily completion")
		return
	}

	h.respondJSON(w, http.StatusCreated, DailyCompleteResponse{Ok: true})
}
