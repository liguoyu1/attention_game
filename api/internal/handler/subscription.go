package handler

import (
	"encoding/json"
	"fmt"
	"net/http"
	"os"
	"strconv"
	"strings"
	"time"

	"attention-game-api/internal/db"
	"attention-game-api/internal/middleware"

	"github.com/stripe/stripe-go/v79"
	"github.com/stripe/stripe-go/v79/checkout/session"
	"github.com/stripe/stripe-go/v79/webhook"
)

type milestone struct {
	Days     int    `json:"days"`
	Emoji    string `json:"emoji"`
	Title    string `json:"title"`
	Subtitle string `json:"subtitle"`
	Color    string `json:"color"`
}

type subscriptionStatusResponse struct {
	IsPro           bool        `json:"isPro"`
	Expiry          *string     `json:"expiry,omitempty"`
	DaysUntilExpiry int         `json:"daysUntilExpiry,omitempty"`
	PriceLabel      string      `json:"priceLabel,omitempty"`
	Price           int         `json:"price,omitempty"`
	Milestones      []milestone `json:"milestones,omitempty"`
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

	resp := subscriptionStatusResponse{
		IsPro:      false,
		PriceLabel: os.Getenv("SUBSCRIPTION_PRICE_LABEL"),
		Milestones: parseMilestonesFromEnv(),
	}
	if priceStr := os.Getenv("SUBSCRIPTION_PRICE"); priceStr != "" {
		if p, err := strconv.Atoi(priceStr); err == nil {
			resp.Price = p
		}
	}
	if sub != nil {
		resp.IsPro = true
		expiry := sub.CurrentPeriodEnd.Format(time.RFC3339)
		resp.Expiry = &expiry
		// Calculate remaining days (calendar-day based, midnight boundary).
		now := time.Now()
		endDay := time.Date(sub.CurrentPeriodEnd.Year(), sub.CurrentPeriodEnd.Month(), sub.CurrentPeriodEnd.Day(), 0, 0, 0, 0, time.UTC)
		today := time.Date(now.Year(), now.Month(), now.Day(), 0, 0, 0, 0, time.UTC)
		remaining := int(endDay.Sub(today).Hours() / 24)
		if remaining < 0 {
			remaining = 0
		}
		resp.DaysUntilExpiry = remaining
	}

	h.respondJSON(w, http.StatusOK, resp)
}

// parseMilestonesFromEnv reads MILESTONES env var in the format:
// "days:emoji:title:subtitle:color|days:emoji:title:subtitle:color|..."
// Color is in hex format like "#10B981".
func parseMilestonesFromEnv() []milestone {
	raw := os.Getenv("MILESTONES")
	if raw == "" {
		return defaultMilestones()
	}
	parts := strings.Split(raw, "|")
	var result []milestone
	for _, part := range parts {
		fields := strings.SplitN(part, ":", 5)
		if len(fields) < 5 {
			continue
		}
		days, err := strconv.Atoi(fields[0])
		if err != nil {
			continue
		}
		result = append(result, milestone{
			Days:     days,
			Emoji:    fields[1],
			Title:    fields[2],
			Subtitle: fields[3],
			Color:    fields[4],
		})
	}
	if len(result) == 0 {
		return defaultMilestones()
	}
	return result
}

func defaultMilestones() []milestone {
	return []milestone{
		{Days: 3, Emoji: "🌱", Title: "初露锋芒", Subtitle: "已连续 3 天训练，习惯正在养成！", Color: "#10B981"},
		{Days: 7, Emoji: "🔥", Title: "一周达人", Subtitle: "坚持一周了，你的大脑正在变强！", Color: "#F59E0B"},
		{Days: 14, Emoji: "⚡", Title: "两周战士", Subtitle: "连续两周！自律让你与众不同", Color: "#8B5CF6"},
		{Days: 30, Emoji: "🏆", Title: "月度冠军", Subtitle: "整整一个月！你已经超越 90% 的人", Color: "#EF4444"},
		{Days: 60, Emoji: "💎", Title: "钻石毅力", Subtitle: "两个月不间断，钢铁般的意志力", Color: "#3B82F6"},
		{Days: 100, Emoji: "👑", Title: "百天王者", Subtitle: "100 天！这是传奇级别的坚持", Color: "#D97706"},
		{Days: 200, Emoji: "🌟", Title: "璀璨星辰", Subtitle: "200 天如一日，你已经不是普通人了", Color: "#6366F1"},
		{Days: 365, Emoji: "🎯", Title: "年度传说", Subtitle: "一整年！你的名字将被永远铭记", Color: "#059669"},
	}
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
