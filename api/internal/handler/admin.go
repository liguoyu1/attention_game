package handler

import (
	"net/http"
)

// HandleResetData truncates all user-generated data tables (dev only).
func (h *Handler) HandleResetData(w http.ResponseWriter, r *http.Request) {
	ctx := r.Context()
	tables := []string{"scores", "daily_completions", "challenges", "tournament_entries", "tournaments", "subscriptions", "stripe_checkout_sessions"}
	for _, t := range tables {
		if _, err := h.DB.Pool.Exec(ctx, "TRUNCATE TABLE "+t+" CASCADE"); err != nil {
			h.respondError(w, http.StatusInternalServerError, "failed to truncate "+t+": "+err.Error())
			return
		}
	}
	h.respondJSON(w, http.StatusOK, map[string]string{"ok": "all data reset"})
}
