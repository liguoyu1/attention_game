package handler

import (
	"encoding/json"
	"net/http"
	"os"
	"time"

	"attention-game-api/internal/middleware"

	"github.com/golang-jwt/jwt/v5"
	"github.com/google/uuid"
	"golang.org/x/crypto/bcrypt"
)

// AuthResponse is the response for anonymous auth / email auth.
type AuthResponse struct {
	Token       string `json:"token"`
	PlayerID    string `json:"playerId,omitempty"`
	Email       string `json:"email,omitempty"`
	DisplayName string `json:"displayName,omitempty"`
}

type registerRequest struct {
	Email       string `json:"email"`
	Password    string `json:"password"`
	DisplayName string `json:"displayName,omitempty"`
}

type loginRequest struct {
	Email    string `json:"email"`
	Password string `json:"password"`
}

type linkEmailRequest struct {
	Email    string `json:"email"`
	Password string `json:"password"`
}

// HandleAnonymousAuth creates a new anonymous player.
func (h *Handler) HandleAnonymousAuth(w http.ResponseWriter, r *http.Request) {
	token := uuid.New().String()

	player, err := h.DB.CreatePlayer(r.Context(), token)
	if err != nil {
		h.respondError(w, http.StatusInternalServerError, "failed to create player")
		return
	}

	h.respondJSON(w, http.StatusCreated, AuthResponse{Token: player.Token, PlayerID: player.ID})
}

// HandleRegister registers a new player with email + password.
func (h *Handler) HandleRegister(w http.ResponseWriter, r *http.Request) {
	var req registerRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		h.respondError(w, http.StatusBadRequest, "invalid request body")
		return
	}
	if req.Email == "" || req.Password == "" {
		h.respondError(w, http.StatusBadRequest, "email and password are required")
		return
	}
	if len(req.Password) < 6 {
		h.respondError(w, http.StatusBadRequest, "password must be at least 6 characters")
		return
	}

	existing, _ := h.DB.GetPlayerByEmail(r.Context(), req.Email)
	if existing != nil {
		h.respondError(w, http.StatusConflict, "email already registered")
		return
	}

	hash, err := bcrypt.GenerateFromPassword([]byte(req.Password), bcrypt.DefaultCost)
	if err != nil {
		h.respondError(w, http.StatusInternalServerError, "failed to hash password")
		return
	}

	player, err := h.DB.CreatePlayerWithEmail(r.Context(), req.Email, string(hash), req.DisplayName)
	if err != nil {
		h.respondError(w, http.StatusInternalServerError, "failed to create player")
		return
	}

	token, err := generateJWT(player.ID, req.Email)
	if err != nil {
		h.respondError(w, http.StatusInternalServerError, "failed to generate token")
		return
	}

	h.respondJSON(w, http.StatusCreated, AuthResponse{
		Token: token, PlayerID: player.ID, Email: req.Email, DisplayName: player.DisplayName,
	})
}

// HandleLogin authenticates with email + password and returns a JWT.
func (h *Handler) HandleLogin(w http.ResponseWriter, r *http.Request) {
	var req loginRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		h.respondError(w, http.StatusBadRequest, "invalid request body")
		return
	}

	player, err := h.DB.GetPlayerByEmail(r.Context(), req.Email)
	if err != nil || player == nil {
		h.respondError(w, http.StatusUnauthorized, "invalid email or password")
		return
	}

	if err := bcrypt.CompareHashAndPassword([]byte(player.PasswordHash), []byte(req.Password)); err != nil {
		h.respondError(w, http.StatusUnauthorized, "invalid email or password")
		return
	}

	token, err := generateJWT(player.ID, req.Email)
	if err != nil {
		h.respondError(w, http.StatusInternalServerError, "failed to generate token")
		return
	}

	h.respondJSON(w, http.StatusOK, AuthResponse{
		Token: token, PlayerID: player.ID, Email: req.Email, DisplayName: player.DisplayName,
	})
}

// HandleLinkEmail links an email + password to an existing authenticated player.
func (h *Handler) HandleLinkEmail(w http.ResponseWriter, r *http.Request) {
	playerID, ok := middleware.GetPlayerID(r.Context())
	if !ok || playerID == "" {
		h.respondError(w, http.StatusUnauthorized, "player not authenticated")
		return
	}

	var req linkEmailRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		h.respondError(w, http.StatusBadRequest, "invalid request body")
		return
	}

	existing, _ := h.DB.GetPlayerByEmail(r.Context(), req.Email)
	if existing != nil {
		h.respondError(w, http.StatusConflict, "email already registered to another account")
		return
	}

	hash, err := bcrypt.GenerateFromPassword([]byte(req.Password), bcrypt.DefaultCost)
	if err != nil {
		h.respondError(w, http.StatusInternalServerError, "failed to hash password")
		return
	}

	if err := h.DB.UpdatePlayerEmail(r.Context(), playerID, req.Email, string(hash)); err != nil {
		h.respondError(w, http.StatusInternalServerError, "failed to link email")
		return
	}

	token, err := generateJWT(playerID, req.Email)
	if err != nil {
		h.respondError(w, http.StatusInternalServerError, "failed to generate token")
		return
	}

	h.respondJSON(w, http.StatusOK, AuthResponse{Token: token, PlayerID: playerID, Email: req.Email})
}

// HandleDeleteAccount permanently deletes the authenticated player and all their data.
func (h *Handler) HandleDeleteAccount(w http.ResponseWriter, r *http.Request) {
	playerID, ok := middleware.GetPlayerID(r.Context())
	if !ok || playerID == "" {
		h.respondError(w, http.StatusUnauthorized, "authentication required")
		return
	}

	if err := h.DB.DeletePlayer(r.Context(), playerID); err != nil {
		h.respondError(w, http.StatusInternalServerError, "failed to delete account")
		return
	}

	h.respondJSON(w, http.StatusOK, map[string]string{"status": "deleted"})
}

// generateJWT creates a signed JWT for the given player.
func generateJWT(playerID, email string) (string, error) {
	secret := os.Getenv("JWT_SECRET")
	if secret == "" {
		secret = "attention-forge-dev-secret"
	}
	claims := jwt.MapClaims{
		"player_id": playerID,
		"email":     email,
		"exp":       time.Now().Add(30 * 24 * time.Hour).Unix(),
		"iat":       time.Now().Unix(),
	}
	token := jwt.NewWithClaims(jwt.SigningMethodHS256, claims)
	return token.SignedString([]byte(secret))
}
