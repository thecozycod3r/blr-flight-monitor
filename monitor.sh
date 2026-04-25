#!/usr/bin/env bash
# Thailand Trip Monitor — BLR → Bangkok → Chiang Mai → Bangkok → BLR
# Requires: TELEGRAM_BOT_TOKEN env var

set -euo pipefail

CHAT_ID="-5225730224"
TODAY=$(date '+%d %b %Y')
MSG_FILE="/tmp/msg.json"

# ---------------------------------------------------------------------------
# Price snapshot — populated by last monitor run (update these each run)
# Sources: EaseMyTrip, KAYAK, IndiGo website, KAYAK Nok Air Nov avg
# All prices INR, November 2026 peak-season estimate
# ---------------------------------------------------------------------------

# Leg 1 — BLR -> Bangkok (sorted cheapest → most expensive, excluded airlines removed)
# Excluded: Thai Lion Air, AirAsia Express, Batik Air, Thai Vietjet
LEG1_A_AIRLINE="Air India Express"
LEG1_A_PRICE=12100
LEG1_A_STOPS="direct"
LEG1_A_DEP="18 Nov 16:30"
LEG1_A_ARR="21:35 (BKK)"

LEG1_B_AIRLINE="IndiGo"
LEG1_B_PRICE=12816
LEG1_B_STOPS="direct"
LEG1_B_DEP="17 Nov 05:50"
LEG1_B_ARR="11:20 (BKK)"

LEG1_C_AIRLINE="Air India"
LEG1_C_PRICE=13500
LEG1_C_STOPS="direct"
LEG1_C_DEP="17 Nov 09:05"
LEG1_C_ARR="14:40 (BKK)"

# Leg 2 — CNX -> Bangkok on 2026-11-24
# Nok Air (DD) CNX→DMK: Nov avg ฿1,901 ≈ ₹4,562 (KAYAK)
# Bangkok Airways (PG) CNX→BKK: ~$67 ≈ ₹5,800
LEG2_A_AIRLINE="Nok Air"
LEG2_A_PRICE=4562
LEG2_A_STOPS="direct"
LEG2_A_DEP="24 Nov 07:00"
LEG2_A_ARR="08:15 (DMK)"

LEG2_B_AIRLINE="Bangkok Airways"
LEG2_B_PRICE=5800
LEG2_B_STOPS="direct"
LEG2_B_DEP="24 Nov 07:40"
LEG2_B_ARR="09:05 (BKK)"

# Leg 3 — Bangkok -> BLR (Nov 24–28)
LEG3_A_AIRLINE="Air India Express"
LEG3_A_PRICE=12100
LEG3_A_STOPS="direct"
LEG3_A_DEP="25 Nov 11:00 (BKK)"
LEG3_A_ARR="14:35"

LEG3_B_AIRLINE="IndiGo"
LEG3_B_PRICE=12816
LEG3_B_STOPS="direct"
LEG3_B_DEP="25 Nov 21:00 (BKK)"
LEG3_B_ARR="00:30 (+1)"

# ---------------------------------------------------------------------------
# Best combinations (ranked by total flight cost)
# ---------------------------------------------------------------------------

BEST_TOTAL=$(( LEG1_A_PRICE + LEG2_A_PRICE + LEG3_A_PRICE ))
BACKUP1_TOTAL=$(( LEG1_B_PRICE + LEG2_A_PRICE + LEG3_A_PRICE ))
BACKUP2_TOTAL=$(( LEG1_A_PRICE + LEG2_B_PRICE + LEG3_A_PRICE ))

build_message() {
  printf '✈️ Thailand Trip Monitor — %s\n\n' "$TODAY"
  printf 'Best\n'
  printf 'BLR -> Bangkok: %s | ₹%s | %s | %s → %s\n' \
    "$LEG1_A_AIRLINE" "$LEG1_A_PRICE" "$LEG1_A_STOPS" "$LEG1_A_DEP" "$LEG1_A_ARR"
  printf 'CNX -> Bangkok: %s | ₹%s | %s | %s → %s\n' \
    "$LEG2_A_AIRLINE" "$LEG2_A_PRICE" "$LEG2_A_STOPS" "$LEG2_A_DEP" "$LEG2_A_ARR"
  printf 'Bangkok -> BLR: %s | ₹%s | %s | %s → %s\n' \
    "$LEG3_A_AIRLINE" "$LEG3_A_PRICE" "$LEG3_A_STOPS" "$LEG3_A_DEP" "$LEG3_A_ARR"
  printf 'Total flight cost: ₹%s\n\n' "$BEST_TOTAL"

  printf 'Backup 1\n'
  printf 'BLR -> Bangkok: %s | ₹%s | %s | %s → %s\n' \
    "$LEG1_B_AIRLINE" "$LEG1_B_PRICE" "$LEG1_B_STOPS" "$LEG1_B_DEP" "$LEG1_B_ARR"
  printf 'CNX -> Bangkok: %s | ₹%s | %s | %s → %s\n' \
    "$LEG2_A_AIRLINE" "$LEG2_A_PRICE" "$LEG2_A_STOPS" "$LEG2_A_DEP" "$LEG2_A_ARR"
  printf 'Bangkok -> BLR: %s | ₹%s | %s | %s → %s\n' \
    "$LEG3_A_AIRLINE" "$LEG3_A_PRICE" "$LEG3_A_STOPS" "$LEG3_A_DEP" "$LEG3_A_ARR"
  printf 'Total flight cost: ₹%s\n\n' "$BACKUP1_TOTAL"

  printf 'Backup 2\n'
  printf 'BLR -> Bangkok: %s | ₹%s | %s | %s → %s\n' \
    "$LEG1_A_AIRLINE" "$LEG1_A_PRICE" "$LEG1_A_STOPS" "$LEG1_A_DEP" "$LEG1_A_ARR"
  printf 'CNX -> Bangkok: %s | ₹%s | %s | %s → %s\n' \
    "$LEG2_B_AIRLINE" "$LEG2_B_PRICE" "$LEG2_B_STOPS" "$LEG2_B_DEP" "$LEG2_B_ARR"
  printf 'Bangkok -> BLR: %s | ₹%s | %s | %s → %s\n' \
    "$LEG3_A_AIRLINE" "$LEG3_A_PRICE" "$LEG3_A_STOPS" "$LEG3_A_DEP" "$LEG3_A_ARR"
  printf 'Total flight cost: ₹%s\n\n' "$BACKUP2_TOTAL"

  printf 'Note: Bangkok -> Chiang Mai will be done by bus and is not included in flight total'
}

TEXT=$(build_message)

# Escape for JSON (newlines → \n, double-quotes → \")
ESCAPED=$(printf '%s' "$TEXT" | python3 -c '
import sys, json
text = sys.stdin.read()
print(json.dumps(text)[1:-1])   # strip outer quotes from json.dumps
')

printf '{"chat_id":"%s","text":"%s"}\n' "$CHAT_ID" "$ESCAPED" > "$MSG_FILE"

echo "Message written to $MSG_FILE"
echo "--- Preview ---"
cat "$MSG_FILE" | python3 -m json.tool
echo "--- Sending ---"

curl -s -X POST "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage" \
  -H "Content-Type: application/json" \
  -d @"$MSG_FILE"
echo ""
