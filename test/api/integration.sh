#!/bin/bash
BASE="http://localhost:8080"
PASS=0; FAIL=0
check() {
  local desc="$1" expected="$2" actual="$3"
  if echo "$actual" | grep -q "$expected"; then
    echo "  ✅ $desc"; PASS=$((PASS+1))
  else
    echo "  ❌ $desc"; echo "     expected '$expected', got '$actual'"; FAIL=$((FAIL+1))
  fi
}

echo "=== 1. Health ==="
check "Health returns ok" "ok" "$(curl -s "$BASE/health")"

echo "=== 2. Register ==="
resp=$(curl -s -X POST "$BASE/v1/auth/register" \
  -H "Content-Type: application/json" \
  -d '{"email":"test@example.com","password":"test123456","displayName":"Tester"}')
check "Register returns token" "token" "$resp"

echo "=== 3. Login ==="
resp=$(curl -s -X POST "$BASE/v1/auth/login" \
  -H "Content-Type: application/json" \
  -d '{"email":"test@example.com","password":"test123456"}')
check "Login returns token" "token" "$resp"
TOKEN=$(echo "$resp" | grep -o '"token":"[^"]*"' | cut -d'"' -f4)

echo "=== 4. Submit Score ==="
resp=$(curl -s -X POST "$BASE/v1/scores" \
  -H "Content-Type: application/json" -H "Authorization: Bearer $TOKEN" \
  -d '{"mode":"quickTap","level":1,"score":100,"accuracy":0.95,"maxCombo":10}')
check "Score submitted" "id" "$resp"

echo "=== 5. Leaderboard ==="
check "Leaderboard has entries" "entries" "$(curl -s "$BASE/v1/leaderboard/quickTap")"

echo "=== 6. Subscription Status ==="
check "Subscription returns isPro" "isPro" "$(curl -s "$BASE/v1/subscriptions/status" -H "Authorization: Bearer $TOKEN")"

echo "=== 7. Invalid token → 401 ==="
code=$(curl -s -o /dev/null -w '%{http_code}' -X POST "$BASE/v1/scores" \
  -H 'Content-Type: application/json' -H 'Authorization: Bearer invalidtoken123' \
  -d '{}')
check "Invalid JWT → 401" "401" "$code"

echo "=== 8. Duplicate email → 409 ==="
code=$(curl -s -o /dev/null -w '%{http_code}' -X POST "$BASE/v1/auth/register" \
  -H 'Content-Type: application/json' \
  -d '{"email":"test@example.com","password":"test123456"}')
check "Duplicate email → 409" "409" "$code"

echo ""
echo "=== $PASS passed, $FAIL failed ==="
exit $FAIL
