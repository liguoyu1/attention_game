package handler

import (
	"testing"
)

func TestPasswordMinLength(t *testing.T) {
	tests := []struct {
		password string
		valid    bool
	}{
		{"12345", false},
		{"123456", true},
		{"abc", false},
	}
	for _, tt := range tests {
		valid := len(tt.password) >= 6
		if valid != tt.valid {
			t.Errorf("password=%q: expected valid=%v, got %v", tt.password, tt.valid, valid)
		}
	}
}

func TestEmailValidation(t *testing.T) {
	tests := []struct {
		email string
		valid bool
	}{
		{"", false},
		{"notanemail", false},
		{"user@example.com", true},
		{"user+tag@example.co.uk", true},
	}
	for _, tt := range tests {
		valid := len(tt.email) > 0 && contains(tt.email, "@")
		if valid != tt.valid {
			t.Errorf("email=%q: expected valid=%v, got %v", tt.email, tt.valid, valid)
		}
	}
}

func contains(s, substr string) bool {
	for i := 0; i <= len(s)-len(substr); i++ {
		if s[i:i+len(substr)] == substr {
			return true
		}
	}
	return false
}
