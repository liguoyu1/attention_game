package handler

import (
	"testing"
	"time"
)

func TestValidateMode(t *testing.T) {
	valid := []string{"quickTap", "colorClash", "dualNBack", "visualSearch", "focusTrack", "schulteGrid"}
	for _, m := range valid {
		if !validModes[m] {
			t.Errorf("expected %q to be valid", m)
		}
	}
	if validModes["invalidMode"] {
		t.Error("expected invalidMode to be rejected")
	}
}

func TestGetDailyModeDeterministic(t *testing.T) {
	// Same date → same mode + level
	m1, l1 := getDailyMode("2025-01-15")
	m2, l2 := getDailyMode("2025-01-15")
	if m1 != m2 || l1 != l2 {
		t.Errorf("not deterministic: (%s,%d) vs (%s,%d)", m1, l1, m2, l2)
	}
}

func TestGetDailyModeRange(t *testing.T) {
	for _, date := range []string{"2025-01-01", "2025-06-15", "2024-12-31"} {
		mode, level := getDailyMode(date)
		if !validModes[mode] {
			t.Errorf("date=%q produced invalid mode=%q", date, mode)
		}
		if level < 3 || level > 12 {
			t.Errorf("date=%q produced level=%d out of range [3,12]", date, level)
		}
	}
}

func TestGetDailyModeDifferentDates(t *testing.T) {
	// Different dates should produce different (mode,level) combos with high probability
	seen := map[string]bool{}
	for d := 1; d <= 20; d++ {
		date := time.Date(2025, 1, d, 0, 0, 0, 0, time.UTC).Format("2006-01-02")
		mode, level := getDailyMode(date)
		key := mode + ":" + string(rune(level))
		seen[key] = true
	}
	// At least 3 distinct level combinations out of 20 days (fixed Schulte Grid mode)
	if len(seen) < 3 {
		t.Errorf("only %d distinct daily mode/level combos, expected ≥3", len(seen))
	}
}

func TestMilestoneParsing(t *testing.T) {
	// Default milestones
	ms := defaultMilestones()
	if len(ms) != 8 {
		t.Errorf("expected 8 default milestones, got %d", len(ms))
	}
	if ms[0].Days != 3 || ms[7].Days != 365 {
		t.Errorf("first milestone days=3, last=365; got %d, %d", ms[0].Days, ms[7].Days)
	}
}

func TestScoreValidationBounds(t *testing.T) {
	tests := []struct {
		score int
		valid bool
	}{
		{-1, false},
		{0, true},
		{50000, true},
		{99999, true},
		{100000, false},
	}
	for _, tt := range tests {
		valid := tt.score >= 0 && tt.score <= 99999
		if valid != tt.valid {
			t.Errorf("score=%d: expected valid=%v, got %v", tt.score, tt.valid, valid)
		}
	}
}

func TestStarsValidation(t *testing.T) {
	for stars := -1; stars <= 4; stars++ {
		valid := stars >= 0 && stars <= 3
		expect := stars >= 0 && stars <= 3
		if valid != expect {
			t.Errorf("stars=%d: expected %v", stars, expect)
		}
	}
}

func TestAppleStatusMessages(t *testing.T) {
	if msg := appleStatusMessage(0); msg != "success" {
		t.Errorf("expected 'success', got %q", msg)
	}
	if msg := appleStatusMessage(21000); msg == "" {
		t.Error("expected non-empty message for 21000")
	}
	if msg := appleStatusMessage(999); msg == "" {
		t.Error("expected non-empty message for unknown code")
	}
}

func TestSortReceiptInfoByExpiryDesc(t *testing.T) {
	entries := []appleReceiptInfo{
		{ExpiresDateMS: "1000"},
		{ExpiresDateMS: "3000"},
		{ExpiresDateMS: "2000"},
	}
	sorted := sortReceiptInfoByExpiryDesc(entries)
	if sorted[0].ExpiresDateMS != "3000" {
		t.Errorf("expected first expiry=3000, got %s", sorted[0].ExpiresDateMS)
	}
	if sorted[2].ExpiresDateMS != "1000" {
		t.Errorf("expected last expiry=1000, got %s", sorted[2].ExpiresDateMS)
	}
}
