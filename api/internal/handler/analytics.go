package handler

import (
	"encoding/json"
	"net/http"
	"strings"

	"attention-game-api/internal/middleware"
)

type eventsRequest struct {
	Events    []map[string]interface{} `json:"events"`
	SessionID string                   `json:"sessionId"`
	DeviceID  string                   `json:"deviceId"`
	Platform  string                   `json:"platform"`
	OSVersion string                   `json:"osVersion"`
	Language  string                   `json:"language"`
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

	// Extract client IP.
	ip := r.Header.Get("X-Forwarded-For")
	if ip == "" {
		if idx := strings.LastIndex(r.RemoteAddr, ":"); idx > 0 {
			ip = r.RemoteAddr[:idx]
		} else {
			ip = r.RemoteAddr
		}
	}

	// Inject device info + IP into each event's payload.
	for _, event := range req.Events {
		if req.DeviceID != "" {
			event["device_id"] = req.DeviceID
		}
		if req.Platform != "" {
			event["platform"] = req.Platform
		}
		if req.OSVersion != "" {
			event["os_version"] = req.OSVersion
		}
		if req.Language != "" {
			event["language"] = req.Language
		}
		event["ip"] = ip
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
