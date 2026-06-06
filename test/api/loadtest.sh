#!/bin/bash
# API Load Test: 1k concurrent users
BASE="${1:-http://localhost:8080}"
echo "=== Health (baseline) ==="
hey -n 1000 -c 100 "$BASE/health" 2>&1 | grep -E "Requests|Requests/sec|Total|Slowest|Fastest|99%|100%|Status"

echo ""
echo "=== Leaderboard (read) ==="
hey -n 1000 -c 200 "$BASE/v1/leaderboard/quickTap" 2>&1 | grep -E "Requests|Requests/sec|Total|Slowest|Fastest|99%|100%|Status"

echo ""
echo "=== Auth Login (bcrypt heavy) ==="
hey -n 500 -c 50 -m POST \
  -H "Content-Type: application/json" \
  -d '{"email":"loadtest@test.com","password":"test123456"}' \
  "$BASE/v1/auth/login" 2>&1 | grep -E "Requests|Requests/sec|Total|Slowest|Fastest|99%|100%|Status"

echo ""
echo "=== Score Submit (write-heavy) ==="
# Requires valid token - run after obtaining one
echo "Run with: ./test/api/loadtest.sh <base_url>"
echo "PASS criteria: P99 < 500ms (read), < 1000ms (write), 0% errors"
