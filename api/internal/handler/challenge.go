package handler

import (
	"encoding/json"
	"net/http"

	"github.com/go-chi/chi/v5"
	"attention-game-api/internal/middleware"
)

type createChallengeRequest struct {
	Mode  string `json:"mode"`
	Level int    `json:"level"`
	Score int    `json:"score"`
	Stars int    `json:"stars"`
}

type acceptChallengeRequest struct {
	Score int `json:"score"`
	Stars int `json:"stars"`
}

func (h *Handler) HandleCreateChallenge(w http.ResponseWriter, r *http.Request) {
	playerID, ok := middleware.GetPlayerID(r.Context())
	if !ok {
		h.respondError(w, http.StatusUnauthorized, "authentication required")
		return
	}

	var req createChallengeRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		h.respondError(w, http.StatusBadRequest, "invalid request")
		return
	}

	challenge, err := h.DB.CreateChallenge(r.Context(), playerID, req.Mode, req.Level, req.Score, req.Stars)
	if err != nil {
		h.respondError(w, http.StatusInternalServerError, "failed to create challenge")
		return
	}

	h.respondJSON(w, http.StatusOK, map[string]interface{}{
		"challenge": challenge,
	})
}

func (h *Handler) HandleGetChallenge(w http.ResponseWriter, r *http.Request) {
	code := chi.URLParam(r, "code")
	challenge, err := h.DB.GetChallengeByCode(r.Context(), code)
	if err != nil {
		h.respondError(w, http.StatusInternalServerError, "failed to get challenge")
		return
	}
	if challenge == nil {
		h.respondError(w, http.StatusNotFound, "challenge not found")
		return
	}
	h.respondJSON(w, http.StatusOK, map[string]interface{}{
		"challenge": challenge,
	})
}

func (h *Handler) HandleAcceptChallenge(w http.ResponseWriter, r *http.Request) {
	playerID, ok := middleware.GetPlayerID(r.Context())
	if !ok {
		h.respondError(w, http.StatusUnauthorized, "authentication required")
		return
	}

	code := chi.URLParam(r, "code")
	var req acceptChallengeRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		h.respondError(w, http.StatusBadRequest, "invalid request")
		return
	}

	if err := h.DB.AcceptChallenge(r.Context(), code, playerID, req.Score, req.Stars); err != nil {
		h.respondError(w, http.StatusInternalServerError, "failed to accept challenge")
		return
	}

	h.respondJSON(w, http.StatusOK, map[string]interface{}{
		"ok": true,
	})
}

func (h *Handler) HandleGetMyChallenges(w http.ResponseWriter, r *http.Request) {
	playerID, ok := middleware.GetPlayerID(r.Context())
	if !ok {
		h.respondError(w, http.StatusUnauthorized, "authentication required")
		return
	}

	challenges, err := h.DB.GetMyChallenges(r.Context(), playerID)
	if err != nil {
		h.respondError(w, http.StatusInternalServerError, "failed to get challenges")
		return
	}

	h.respondJSON(w, http.StatusOK, map[string]interface{}{
		"challenges": challenges,
	})
}
