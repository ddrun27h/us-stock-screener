#!/usr/bin/env bash
# Publish slot a scheduled run belongs to: the MOST RECENT slot (any of the three crons) that has already
# passed, regardless of which cron fired. GitHub delivers these crons hours late (12-04: the 22:00 UTC cron
# arrived 10:53 UTC next day and was labelled the 06:00 run) and occasionally a little early (12-04: the
# 22:00 UTC cron started 21:17 UTC). Only the cron's OWN upcoming occurrence may be claimed early (start up
# to EARLY_SEC before it); a late run never jumps ahead to a slot that has not happened yet.
# Usage: gate-slot.sh NOW_EPOCH [CRON_HH:MM]   -> prints the slot as epoch seconds (UTC)
set -euo pipefail
NOW=${1:-$(date -u +%s)}
OWN=${2:-}
SLOTS=${GATE_SLOTS:-"22:00 04:30 11:00"}   # UTC = 06:00 / 12:30 / 19:00 Asia/Taipei
EARLY_SEC=${GATE_EARLY_SEC:-3600}
if [ -n "$OWN" ]; then
  for D in "$(date -u -d "@$NOW" +%F)" "$(date -u -d "@$NOW" +%F) +1 day"; do
    T=$(date -u -d "$(date -u -d "$D" +%F) $OWN" +%s)
    if [ "$T" -gt "$NOW" ] && [ $((T - NOW)) -le "$EARLY_SEC" ]; then echo "$T"; exit 0; fi
  done
fi
REF=$NOW
DAY=$(date -u -d "@$REF" +%F)
BEST=""
for OFF in 0 -1; do
  D=$(date -u -d "$DAY $OFF day" +%F)
  for HM in $SLOTS; do
    T=$(date -u -d "$D $HM" +%s)
    if [ "$T" -le "$REF" ] && { [ -z "$BEST" ] || [ "$T" -gt "$BEST" ]; }; then BEST=$T; fi
  done
done
echo "$BEST"
