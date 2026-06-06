package handler

import (
	"encoding/json"
	"net/http"
	"strconv"

	"attention-game-api/internal/middleware"
)

type submitTournamentRequest struct {
	Score    int     `json:"score"`
	Accuracy float32 `json:"accuracy"`
	Stars    int     `json:"stars"`
}

// HandleGetCurrentTournament returns the current week's tournament info.
func (h *Handler) HandleGetCurrentTournament(w http.ResponseWriter, r *http.Request) {
	playerID, _ := middleware.GetPlayerID(r.Context())

	tournament, err := h.DB.GetOrCreateCurrentTournament(r.Context())
	if err != nil {
		h.respondError(w, http.StatusInternalServerError, "failed to get tournament")
		return
	}

	resp := map[string]interface{}{
		"id":        tournament.ID,
		"weekStart": tournament.WeekStart,
		"weekEnd":   tournament.WeekEnd,
		"themeMode": tournament.ThemeMode,
		"status":    tournament.Status,
	}

	if playerID != "" {
		entry, err := h.DB.GetTournamentPlayerEntry(r.Context(), tournament.ID, playerID)
		if err == nil && entry != nil {
			resp["myEntry"] = entry
		}
	}

	h.respondJSON(w, http.StatusOK, resp)
}

// HandleSubmitTournament submits a score to the current tournament.
func (h *Handler) HandleSubmitTournament(w http.ResponseWriter, r *http.Request) {
	playerID, _ := middleware.GetPlayerID(r.Context())
	if playerID == "" {
		h.respondError(w, http.StatusUnauthorized, "authentication required")
		return
	}

	var req submitTournamentRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		h.respondError(w, http.StatusBadRequest, "invalid request body")
		return
	}

	tournament, err := h.DB.GetOrCreateCurrentTournament(r.Context())
	if err != nil {
		h.respondError(w, http.StatusInternalServerError, "failed to get tournament")
		return
	}

	entriesToday, err := h.DB.SubmitTournamentScore(
		r.Context(), tournament.ID, playerID,
		req.Score, req.Accuracy, req.Stars,
	)
	if err != nil {
		h.respondError(w, http.StatusInternalServerError, "failed to submit score")
		return
	}

	h.respondJSON(w, http.StatusOK, map[string]interface{}{
		"ok":           true,
		"entriesToday": entriesToday,
	})
}

// HandleGetTournamentLeaderboard returns the current tournament leaderboard.
func (h *Handler) HandleGetTournamentLeaderboard(w http.ResponseWriter, r *http.Request) {
	limitStr := r.URL.Query().Get("limit")
	offsetStr := r.URL.Query().Get("offset")

	limit, _ := strconv.Atoi(limitStr)
	if limit <= 0 || limit > 100 {
		limit = 50
	}
	offset, _ := strconv.Atoi(offsetStr)
	if offset < 0 {
		offset = 0
	}

	tournament, err := h.DB.GetOrCreateCurrentTournament(r.Context())
	if err != nil {
		h.respondError(w, http.StatusInternalServerError, "failed to get tournament")
		return
	}

	entries, total, err := h.DB.GetTournamentLeaderboard(r.Context(), tournament.ID, limit, offset)
	if err != nil {
		h.respondError(w, http.StatusInternalServerError, "failed to get leaderboard")
		return
	}

	playerID, _ := middleware.GetPlayerID(r.Context())
	var myEntry *map[string]interface{}
	if playerID != "" {
		entry, err := h.DB.GetTournamentPlayerEntry(r.Context(), tournament.ID, playerID)
		if err == nil && entry != nil {
			myEntry = &map[string]interface{}{
				"playerId": entry.PlayerID,
				"score":    entry.Score,
				"accuracy": entry.Accuracy,
				"stars":    entry.Stars,
				"rank":     entry.Rank,
			}
		}
	}

	h.respondJSON(w, http.StatusOK, map[string]interface{}{
		"entries": entries,
		"myEntry": myEntry,
		"total":   total,
		"limit":   limit,
		"offset":  offset,
	})
}

// HandleGetTournamentHistory returns past tournament results.
func (h *Handler) HandleGetTournamentHistory(w http.ResponseWriter, r *http.Request) {
	tournaments, err := h.DB.GetTournamentHistory(r.Context(), 10)
	if err != nil {
		h.respondError(w, http.StatusInternalServerError, "failed to get history")
		return
	}
	h.respondJSON(w, http.StatusOK, map[string]interface{}{
		"tournaments": tournaments,
	})
}
