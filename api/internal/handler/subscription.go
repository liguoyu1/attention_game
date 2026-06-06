package handler

import (
	"encoding/json"
	"fmt"
	"net/http"
	"os"
	"time"

	"attention-game-api/internal/db"
	"attention-game-api/internal/middleware"

	"github.com/stripe/stripe-go/v79"
	"github.com/stripe/stripe-go/v79/checkout/session"
	"github.com/stripe/stripe-go/v79/webhook"
)

type subscriptionStatusResponse struct {
	IsPro  bool    `json:"isPro"`
	Expiry *string `json:"expiry,omitempty"`
}

type stripeCheckoutRequest struct{}

type stripeCheckoutResponse struct {
	URL string `json:"url"`
}

type verifyReceiptRequest struct {
	Receipt  string `json:"receipt"`
	Provider string `json:"provider"` // "apple" or "google"
}

// HandleSubscriptionStatus returns the player's current subscription status.
func (h *Handler) HandleSubscriptionStatus(w http.ResponseWriter, r *http.Request) {
	playerID, ok := middleware.GetPlayerID(r.Context())
	if !ok {
		h.respondError(w, http.StatusUnauthorized, "authentication required")
		return
	}

	sub, err := h.DB.GetActiveSubscription(r.Context(), playerID)
	if err != nil {
		h.respondError(w, http.StatusInternalServerError, "failed to get subscription status")
		return
	}

	resp := subscriptionStatusResponse{IsPro: false}
	if sub != nil {
		resp.IsPro = true
		expiry := sub.CurrentPeriodEnd.Format(time.RFC3339)
		resp.Expiry = &expiry
	}

	h.respondJSON(w, http.StatusOK, resp)
}

// HandleStripeCreateCheckout creates a Stripe Checkout Session for subscription.
func (h *Handler) HandleStripeCreateCheckout(w http.ResponseWriter, r *http.Request) {
	playerID, ok := middleware.GetPlayerID(r.Context())
	if !ok {
		h.respondError(w, http.StatusUnauthorized, "authentication required")
		return
	}

	priceID := os.Getenv("STRIPE_PRICE_ID")
	if priceID == "" {
		h.respondError(w, http.StatusInternalServerError, "stripe not configured")
		return
	}

	stripe.Key = os.Getenv("STRIPE_SECRET_KEY")
	if stripe.Key == "" {
		h.respondError(w, http.StatusInternalServerError, "stripe not configured")
		return
	}

	successURL := fmt.Sprintf("https://attentionforge.com/pro?success=true&player_id=%s", playerID)
	cancelURL := "https://attentionforge.com/pro?canceled=true"

	params := &stripe.CheckoutSessionParams{
		Mode: stripe.String(string(stripe.CheckoutSessionModeSubscription)),
		LineItems: []*stripe.CheckoutSessionLineItemParams{
			{
				Price:    stripe.String(priceID),
				Quantity: stripe.Int64(1),
			},
		},
		SuccessURL:        stripe.String(successURL),
		CancelURL:         stripe.String(cancelURL),
		ClientReferenceID: stripe.String(playerID),
		SubscriptionData: &stripe.CheckoutSessionSubscriptionDataParams{
			TrialPeriodDays: stripe.Int64(7),
		},
	}

	s, err := session.New(params)
	if err != nil {
		h.respondError(w, http.StatusInternalServerError, "failed to create checkout session")
		return
	}

	// Record session
	if err := h.DB.CreateCheckoutSession(r.Context(), playerID, s.ID); err != nil {
		// Log but don't fail — session was created on Stripe
	}

	h.respondJSON(w, http.StatusOK, stripeCheckoutResponse{URL: s.URL})
}

// HandleStripeWebhook processes Stripe webhook events.
func (h *Handler) HandleStripeWebhook(w http.ResponseWriter, r *http.Request) {
	payload := make([]byte, r.ContentLength)
	if _, err := r.Body.Read(payload); err != nil {
		h.respondError(w, http.StatusBadRequest, "failed to read body")
		return
	}

	whSecret := os.Getenv("STRIPE_WEBHOOK_SECRET")
	event, err := webhook.ConstructEvent(payload, r.Header.Get("Stripe-Signature"), whSecret)
	if err != nil {
		h.respondError(w, http.StatusBadRequest, "invalid signature")
		return
	}

	switch event.Type {
	case "checkout.session.completed":
		var cs stripe.CheckoutSession
		if err := json.Unmarshal(event.Data.Raw, &cs); err != nil {
			h.respondError(w, http.StatusBadRequest, "failed to parse event")
			return
		}

		playerID := cs.ClientReferenceID
		sub := db.Subscription{
			PlayerID:               playerID,
			Provider:               "stripe",
			ProviderSubscriptionID: cs.Subscription.ID,
			Status:                 "active",
			CurrentPeriodStart:     time.Now(),
			CurrentPeriodEnd:       time.Now().AddDate(0, 1, 0), // 1 month
		}
		if err := h.DB.UpsertSubscription(r.Context(), sub); err != nil {
			h.respondError(w, http.StatusInternalServerError, "failed to save subscription")
			return
		}

		// Mark checkout session as completed
		h.DB.UpdateCheckoutSessionStatus(r.Context(), cs.ID, "completed")

	case "invoice.paid":
		var invoice stripe.Invoice
		if err := json.Unmarshal(event.Data.Raw, &invoice); err != nil {
			h.respondError(w, http.StatusBadRequest, "failed to parse event")
			return
		}

		// Update period end
		sub := db.Subscription{
			ProviderSubscriptionID: invoice.Subscription.ID,
			Status:                 "active",
			CurrentPeriodStart:     time.Unix(invoice.PeriodStart, 0),
			CurrentPeriodEnd:       time.Unix(invoice.PeriodEnd, 0),
		}
		h.DB.UpsertSubscription(r.Context(), sub)

	case "customer.subscription.deleted":
		var subEvent stripe.Subscription
		if err := json.Unmarshal(event.Data.Raw, &subEvent); err != nil {
			h.respondError(w, http.StatusBadRequest, "failed to parse event")
			return
		}
		h.DB.CancelSubscription(r.Context(), subEvent.ID)

	case "customer.subscription.updated":
		var subEvent stripe.Subscription
		if err := json.Unmarshal(event.Data.Raw, &subEvent); err != nil {
			h.respondError(w, http.StatusBadRequest, "failed to parse event")
			return
		}
		if subEvent.Status == stripe.SubscriptionStatusCanceled {
			h.DB.CancelSubscription(r.Context(), subEvent.ID)
		}
	}

	h.respondJSON(w, http.StatusOK, map[string]string{"received": "true"})
}

// HandleVerifyReceipt verifies Apple/Google Play subscription receipts.
func (h *Handler) HandleVerifyReceipt(w http.ResponseWriter, r *http.Request) {
	playerID, ok := middleware.GetPlayerID(r.Context())
	if !ok {
		h.respondError(w, http.StatusUnauthorized, "authentication required")
		return
	}

	var req verifyReceiptRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		h.respondError(w, http.StatusBadRequest, "invalid request")
		return
	}

	// Stub: for production, verify with Apple/Google servers.
	// Apple: POST https://buy.itunes.apple.com/verifyReceipt
	// Google: POST https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{package}/purchases/subscriptions/{subscriptionId}/tokens/{token}

	sub := db.Subscription{
		PlayerID:               playerID,
		Provider:               req.Provider,
		ProviderSubscriptionID: req.Receipt,
		Status:                 "active",
		CurrentPeriodStart:     time.Now(),
		CurrentPeriodEnd:       time.Now().AddDate(0, 1, 0),
	}
	if err := h.DB.UpsertSubscription(r.Context(), sub); err != nil {
		h.respondError(w, http.StatusInternalServerError, "failed to save subscription")
		return
	}

	h.respondJSON(w, http.StatusOK, subscriptionStatusResponse{IsPro: true})
}
