package main

import (
	"context"
	"log"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	"attention-game-api/internal/db"
	"attention-game-api/internal/handler"
	"attention-game-api/internal/middleware"

	"github.com/go-chi/chi/v5"
	chimiddleware "github.com/go-chi/chi/v5/middleware"
	"github.com/go-chi/cors"
)

func main() {
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}

	databaseURL := os.Getenv("DATABASE_URL")
	if databaseURL == "" {
		log.Fatal("DATABASE_URL environment variable is required")
	}

	// Initialize database
	ctx := context.Background()
	database, err := db.New(ctx, databaseURL)
	if err != nil {
		log.Fatalf("failed to initialize database: %v", err)
	}
	defer database.Close()
	log.Println("database connected and migrated")

	// Initialize handler
	h := handler.New(database)

	// Setup router
	r := chi.NewRouter()

	// Global middleware
	r.Use(chimiddleware.RequestID)
	r.Use(chimiddleware.RealIP)
	r.Use(handler.LoggingMiddleware)
	r.Use(chimiddleware.Recoverer)
	r.Use(chimiddleware.Timeout(30 * time.Second))

	// CORS
	r.Use(cors.Handler(cors.Options{
		AllowedOrigins:   []string{"*"},
		AllowedMethods:   []string{"GET", "POST", "PUT", "DELETE", "OPTIONS"},
		AllowedHeaders:   []string{"Accept", "Authorization", "Content-Type", "X-Request-ID"},
		ExposedHeaders:   []string{"Link"},
		AllowCredentials: false,
		MaxAge:           300,
	}))

	// Health check
	r.Get("/health", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		w.WriteHeader(http.StatusOK)
		w.Write([]byte(`{"status":"ok"}`))
	})

	// API routes
	r.Route("/v1", func(r chi.Router) {
		// Auth - no auth required
		r.Post("/auth/anonymous", h.HandleAnonymousAuth)
		r.Post("/auth/register", h.HandleRegister)
		r.Post("/auth/login", h.HandleLogin)

		// Link email - requires auth
		r.With(middleware.OptionalAuthMiddleware(database)).Post("/auth/link-email", middleware.AuthRequired(h.HandleLinkEmail))

		// Leaderboard - auth optional
		r.With(middleware.OptionalAuthMiddleware(database)).Get("/leaderboard/{mode}", h.HandleGetLeaderboard)

		// Scores - auth required
		r.Group(func(r chi.Router) {
			r.Use(middleware.AuthMiddleware(database))
			r.Delete("/auth/account", h.HandleDeleteAccount)
			r.Post("/scores", h.HandleSubmitScore)

			// Daily challenges - auth required
			r.Get("/daily", h.HandleGetDaily)
			r.Post("/daily/complete", h.HandleDailyComplete)

			// Tournament - auth required
			r.Post("/tournament/submit", h.HandleSubmitTournament)

			// Friend challenges - auth required
			r.Post("/challenges/create", h.HandleCreateChallenge)
			r.Get("/challenges/my", h.HandleGetMyChallenges)

			// Subscription - auth required
			r.Get("/subscriptions/status", h.HandleSubscriptionStatus)
			r.Post("/subscriptions/stripe/create-checkout", h.HandleStripeCreateCheckout)
			r.Post("/subscriptions/verify-receipt", h.HandleVerifyReceipt)
		})

		// Tournament - auth optional
		r.With(middleware.OptionalAuthMiddleware(database)).Get("/tournament/current", h.HandleGetCurrentTournament)
		r.With(middleware.OptionalAuthMiddleware(database)).Get("/tournament/leaderboard", h.HandleGetTournamentLeaderboard)
		r.With(middleware.OptionalAuthMiddleware(database)).Get("/tournament/history", h.HandleGetTournamentHistory)

		// Friend challenges - auth optional
		r.With(middleware.OptionalAuthMiddleware(database)).Get("/challenges/{code}", h.HandleGetChallenge)
		r.With(middleware.OptionalAuthMiddleware(database)).Post("/challenges/{code}/accept", h.HandleAcceptChallenge)

		// Admin reset - no auth (dev only)
		r.Post("/admin/reset", h.HandleResetData)

		// Analytics - auth optional
		r.With(middleware.OptionalAuthMiddleware(database)).Post("/analytics/events", h.HandleAnalyticsEvents)
		r.With(middleware.OptionalAuthMiddleware(database)).Post("/analytics/errors", h.HandleAnalyticsError)

		// Subscription webhook - no auth
		r.Post("/subscriptions/stripe/webhook", h.HandleStripeWebhook)
	})

	// Server with graceful shutdown
	srv := &http.Server{
		Addr:         ":" + port,
		Handler:      r,
		ReadTimeout:  10 * time.Second,
		WriteTimeout: 15 * time.Second,
		IdleTimeout:  60 * time.Second,
	}

	// Start server in goroutine
	go func() {
		log.Printf("server starting on :%s", port)
		if err := srv.ListenAndServe(); err != nil && err != http.ErrServerClosed {
			log.Fatalf("server error: %v", err)
		}
	}()

	// Wait for interrupt signal
	quit := make(chan os.Signal, 1)
	signal.Notify(quit, syscall.SIGINT, syscall.SIGTERM)
	<-quit

	log.Println("shutting down server...")

	shutdownCtx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()

	if err := srv.Shutdown(shutdownCtx); err != nil {
		log.Fatalf("server forced to shutdown: %v", err)
	}
	log.Println("server stopped")
}
