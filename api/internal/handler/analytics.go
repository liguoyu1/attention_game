package handler

import (
	"encoding/json"
	"net/http"

	"attention-game-api/internal/middleware"
)

type eventsRequest struct {
	Events    []map[string]interface{} `json:"events"`
	SessionID string                   `json:"sessionId"`
}

type errorReportRequest struct {
	Error     string `json:"error"`
	Stack     string `json:"stack"`
	SessionID string `json:"sessionId"`
}

// HandleAnalyticsEvents batch-inserts analytics events.
func (h *Handler) HandleAnalyticsEvents(w http.ResponseWriter, r *http.Request) {
	playerID, _ := middleware.GetPlayerID(r.Context())

	var req eventsRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		h.respondError(w, http.StatusBadRequest, "invalid request body")
		return
	}

	if err := h.DB.InsertAnalyticsEvents(r.Context(), playerID, req.SessionID, req.Events); err != nil {
		h.respondError(w, http.StatusInternalServerError, "failed to store events")
		return
	}

	h.respondJSON(w, http.StatusCreated, map[string]bool{"ok": true})
}

// HandleAnalyticsError stores a client-side error report.
func (h *Handler) HandleAnalyticsError(w http.ResponseWriter, r *http.Request) {
	playerID, _ := middleware.GetPlayerID(r.Context())

	var req errorReportRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		h.respondError(w, http.StatusBadRequest, "invalid request body")
		return
	}

	if err := h.DB.InsertAnalyticsError(r.Context(), playerID, req.SessionID, req.Error, req.Stack); err != nil {
		h.respondError(w, http.StatusInternalServerError, "failed to store error")
		return
	}

	h.respondJSON(w, http.StatusCreated, map[string]bool{"ok": true})
}
