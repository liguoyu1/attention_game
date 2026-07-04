package handler

import (
	"bytes"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"os"
	"sort"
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

	successURL := os.Getenv("STRIPE_SUCCESS_URL")
	if successURL == "" {
		successURL = fmt.Sprintf("https://attentionforge.com/pro?success=true&player_id=%s", playerID)
	}
	cancelURL := os.Getenv("STRIPE_CANCEL_URL")
	if cancelURL == "" {
		cancelURL = "https://attentionforge.com/pro?canceled=true"
	}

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

const (
	appleProductionURL = "https://buy.itunes.apple.com/verifyReceipt"
	appleSandboxURL    = "https://sandbox.itunes.apple.com/verifyReceipt"
)

// appleReceiptRequest is sent to Apple's verifyReceipt endpoint.
type appleReceiptRequest struct {
	ReceiptData    string `json:"receipt-data"`
	Password       string `json:"password,omitempty"`
	ExcludeOldTxns bool   `json:"exclude-old-transactions,omitempty"`
}

// appleReceiptResponse is the response from Apple's verifyReceipt endpoint.
type appleReceiptResponse struct {
	Status             int                   `json:"status"`
	Environment        string                `json:"environment"`
	Receipt            *appleReceipt         `json:"receipt,omitempty"`
	LatestReceiptInfo  []appleReceiptInfo    `json:"latest_receipt_info,omitempty"`
	LatestReceipt      string                `json:"latest_receipt,omitempty"`
	IsRetryable        bool                  `json:"is-retryable,omitempty"`
}

type appleReceipt struct {
	BundleID             string             `json:"bundle_id"`
	AppVersion           string             `json:"app_version"`
	InApp                []appleReceiptInfo `json:"in_app"`
	OriginalPurchaseDate string             `json:"original_purchase_date"`
	ReceiptCreationDate  string             `json:"receipt_creation_date"`
}

type appleReceiptInfo struct {
	ProductID         string `json:"product_id"`
	TransactionID     string `json:"transaction_id"`
	OriginalTxID      string `json:"original_transaction_id"`
	PurchaseDate      string `json:"purchase_date"`
	PurchaseDateMS    string `json:"purchase_date_ms"`
	ExpiresDate       string `json:"expires_date"`
	ExpiresDateMS     string `json:"expires_date_ms"`
	IsTrialPeriod     string `json:"is_trial_period"`
	IsInIntroOffer    string `json:"is_in_intro_offer_period"`
	CancellationDate  string `json:"cancellation_date"`
	WebOrderLineItemID string `json:"web_order_line_item_id"`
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

	switch req.Provider {
	case "appstore":
		h.handleAppleReceipt(w, r, playerID, req.Receipt)
	case "googleplay":
		h.handleGooglePlayReceipt(w, r, playerID, req.Receipt)
	default:
		h.respondError(w, http.StatusBadRequest, "unknown provider: must be 'appstore' or 'googleplay'")
	}
}

func (h *Handler) handleAppleReceipt(w http.ResponseWriter, r *http.Request, playerID, receiptData string) {
	sharedSecret := os.Getenv("APPSTORE_SHARED_SECRET")

	// Try production first; if Apple returns 21007 (sandbox receipt sent to production),
	// retry with the sandbox URL.
	status, resp, err := h.callAppleVerifyReceipt(appleProductionURL, receiptData, sharedSecret)
	if err != nil {
		h.respondError(w, http.StatusInternalServerError, "receipt verification failed")
		return
	}

	if status == 21007 {
		// Sandbox receipt sent to production — retry with sandbox URL.
		status, resp, err = h.callAppleVerifyReceipt(appleSandboxURL, receiptData, sharedSecret)
		if err != nil {
			h.respondError(w, http.StatusInternalServerError, "receipt verification failed")
			return
		}
	}

	if status != 0 {
		msg := appleStatusMessage(status)
		h.respondError(w, http.StatusBadRequest, msg)
		return
	}

	// Resolve the latest subscription info.
	var productID string
	var expiresDate time.Time
	var isLifetime bool

	// For auto-renewable subscriptions, iterate latest_receipt_info (sorted by expires_date descending).
	if len(resp.LatestReceiptInfo) > 0 {
		sorted := sortReceiptInfoByExpiryDesc(resp.LatestReceiptInfo)
		latest := sorted[0]
		productID = latest.ProductID

		if latest.ExpiresDateMS != "" {
			ms, err := strconv.ParseInt(latest.ExpiresDateMS, 10, 64)
			if err == nil {
				expiresDate = time.UnixMilli(ms)
			}
		}

		// If cancelled, treat as expired.
		if latest.CancellationDate != "" {
			expiresDate = time.Now().Add(-24 * time.Hour) // already cancelled
		}
	} else if resp.Receipt != nil && len(resp.Receipt.InApp) > 0 {
		// Non-consumable / legacy receipt — pick the latest purchase.
		sorted := sortReceiptInfoByPurchaseDateDesc(resp.Receipt.InApp)
		latest := sorted[0]
		productID = latest.ProductID

		// Non-consumable products never expire — set far future.
		// Check if it's a lifetime product.
		if strings.Contains(productID, "lifetime") {
			isLifetime = true
			expiresDate = time.Now().Add(100 * 365 * 24 * time.Hour) // 100 years
		}
	}

	if productID == "" {
		h.respondError(w, http.StatusBadRequest, "no valid subscription found in receipt")
		return
	}

	if expiresDate.IsZero() && !isLifetime {
		h.respondError(w, http.StatusBadRequest, "could not determine subscription expiry")
		return
	}

	// Determine period end for DB.
	periodEnd := expiresDate
	if isLifetime {
		periodEnd = time.Now().Add(100 * 365 * 24 * time.Hour)
	}

	sub := db.Subscription{
		PlayerID:               playerID,
		Provider:               "appstore",
		ProviderSubscriptionID: productID,
		Status:                 "active",
		CurrentPeriodStart:     time.Now(),
		CurrentPeriodEnd:       periodEnd,
	}
	if err := h.DB.UpsertSubscription(r.Context(), sub); err != nil {
		h.respondError(w, http.StatusInternalServerError, "failed to save subscription")
		return
	}

	// Mark the receipt as stored receipt_data for audit.
	_ = receiptData // could log or store for analytics

	h.respondJSON(w, http.StatusOK, subscriptionStatusResponse{IsPro: true})
}

// callAppleVerifyReceipt sends the receipt to Apple's verification endpoint and returns the parsed response.
func (h *Handler) callAppleVerifyReceipt(url, receiptData, sharedSecret string) (int, *appleReceiptResponse, error) {
	body := appleReceiptRequest{
		ReceiptData:    receiptData,
		Password:       sharedSecret,
		ExcludeOldTxns: true,
	}
	payload, err := json.Marshal(body)
	if err != nil {
		return -1, nil, fmt.Errorf("failed to marshal apple request: %w", err)
	}

	resp, err := http.Post(url, "application/json", bytes.NewReader(payload))
	if err != nil {
		return -1, nil, fmt.Errorf("apple verifyReceipt request failed: %w", err)
	}
	defer resp.Body.Close()

	raw, err := io.ReadAll(resp.Body)
	if err != nil {
		return -1, nil, fmt.Errorf("failed to read apple response: %w", err)
	}

	var appleResp appleReceiptResponse
	if err := json.Unmarshal(raw, &appleResp); err != nil {
		return -1, nil, fmt.Errorf("failed to parse apple response: %w", err)
	}

	return appleResp.Status, &appleResp, nil
}

// sortReceiptInfoByExpiryDesc sorts receipt info entries by expires_date_ms descending.
// The latest (most recent/furthest-future) entry comes first.
func sortReceiptInfoByExpiryDesc(entries []appleReceiptInfo) []appleReceiptInfo {
	sorted := make([]appleReceiptInfo, len(entries))
	copy(sorted, entries)
	sort.Slice(sorted, func(i, j int) bool {
		msI, errI := strconv.ParseInt(sorted[i].ExpiresDateMS, 10, 64)
		msJ, errJ := strconv.ParseInt(sorted[j].ExpiresDateMS, 10, 64)
		if errI != nil || errJ != nil {
			return sorted[i].PurchaseDateMS > sorted[j].PurchaseDateMS
		}
		return msI > msJ
	})
	return sorted
}

// sortReceiptInfoByPurchaseDateDesc sorts receipt info entries by purchase_date_ms descending.
func sortReceiptInfoByPurchaseDateDesc(entries []appleReceiptInfo) []appleReceiptInfo {
	sorted := make([]appleReceiptInfo, len(entries))
	copy(sorted, entries)
	sort.Slice(sorted, func(i, j int) bool {
		msI, errI := strconv.ParseInt(sorted[i].PurchaseDateMS, 10, 64)
		msJ, errJ := strconv.ParseInt(sorted[j].PurchaseDateMS, 10, 64)
		if errI != nil || errJ != nil {
			return false
		}
		return msI > msJ
	})
	return sorted
}

// appleStatusMessage returns a human-readable message for an Apple verifyReceipt status code.
func appleStatusMessage(status int) string {
	switch status {
	case 0:
		return "success"
	case 21000:
		return "App Store could not read the JSON object"
	case 21002:
		return "receipt data was malformed"
	case 21003:
		return "receipt could not be authenticated"
	case 21004:
		return "shared secret does not match"
	case 21005:
		return "receipt server unavailable"
	case 21006:
		return "subscription expired"
	case 21007:
		return "sandbox receipt sent to production environment"
	case 21008:
		return "production receipt sent to sandbox environment"
	case 21009:
		return "internal data access error"
	case 21010:
		return "user not found"
	default:
		return fmt.Sprintf("unknown Apple status code: %d", status)
	}
}

// ─── Google Play Receipt Verification ─────────────────────────

type googlePlayPurchaseResponse struct {
	StartTimeMillis  string `json:"startTimeMillis"`
	ExpiryTimeMillis string `json:"expiryTimeMillis"`
	AutoRenewing     bool   `json:"autoRenewing"`
	PriceCurrencyCode string `json:"priceCurrencyCode"`
	PriceAmountMicros string `json:"priceAmountMicros"`
	CountryCode      string `json:"countryCode"`
	DeveloperPayload string `json:"developerPayload"`
	CancelReason     *int   `json:"cancelReason,omitempty"`
	UserCancellationTimeMillis string `json:"userCancellationTimeMillis,omitempty"`
	OrderID          string `json:"orderId"`
	PurchaseType     int    `json:"purchaseType"`
	AcknowledgementState int `json:"acknowledgementState"`
	Kind             string `json:"kind"`
}

// handleGooglePlayReceipt verifies a Google Play subscription purchase token.
// Calls the Android Publisher API v3.
func (h *Handler) handleGooglePlayReceipt(w http.ResponseWriter, r *http.Request, playerID, purchaseToken string) {
	packageName := os.Getenv("GOOGLE_PLAY_PACKAGE_NAME")
	if packageName == "" {
		packageName = "com.attentionforge.app"
	}
	subscriptionID := os.Getenv("GOOGLE_PLAY_SUBSCRIPTION_ID")
	if subscriptionID == "" {
		subscriptionID = "attention_forge_pro_monthly"
	}
	accessToken := os.Getenv("GOOGLE_PLAY_ACCESS_TOKEN")

	if accessToken == "" {
		h.respondError(w, http.StatusInternalServerError, "google play not configured")
		return
	}

	url := fmt.Sprintf("https://androidpublisher.googleapis.com/androidpublisher/v3/applications/%s/purchases/subscriptions/%s/tokens/%s",
		packageName, subscriptionID, purchaseToken)

	req, err := http.NewRequestWithContext(r.Context(), "GET", url, nil)
	if err != nil {
		h.respondError(w, http.StatusInternalServerError, "failed to create request")
		return
	}
	req.Header.Set("Authorization", "Bearer "+accessToken)

	resp, err := http.DefaultClient.Do(req)
	if err != nil {
		h.respondError(w, http.StatusInternalServerError, "failed to call google play api")
		return
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusOK {
		body, _ := io.ReadAll(resp.Body)
		h.respondError(w, http.StatusBadRequest, "google play verification failed: "+string(body))
		return
	}

	var purchase googlePlayPurchaseResponse
	if err := json.NewDecoder(resp.Body).Decode(&purchase); err != nil {
		h.respondError(w, http.StatusInternalServerError, "failed to parse google play response")
		return
	}

	expiryMillis, err := strconv.ParseInt(purchase.ExpiryTimeMillis, 10, 64)
	if err != nil || expiryMillis == 0 {
		h.respondError(w, http.StatusBadRequest, "invalid or expired subscription")
		return
	}

	expiresAt := time.UnixMilli(expiryMillis)
	if time.Now().After(expiresAt) {
		h.respondError(w, http.StatusBadRequest, "subscription expired")
		return
	}

	sub := db.Subscription{
		PlayerID:               playerID,
		Provider:               "googleplay",
		ProviderSubscriptionID: purchase.OrderID,
		Status:                 "active",
		CurrentPeriodStart:     time.Now(),
		CurrentPeriodEnd:       expiresAt,
	}
	if err := h.DB.UpsertSubscription(r.Context(), sub); err != nil {
		h.respondError(w, http.StatusInternalServerError, "failed to save subscription")
		return
	}

	h.respondJSON(w, http.StatusOK, subscriptionStatusResponse{IsPro: true})
}
