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
# Off-peak backup crons (GitHub schedules can be late or dropped). Each backup cron belongs to one slot;
# map it to that slot's time so the early-start rule below applies to the slot, not to the backup time.
case "$OWN" in
  22:07|23:07) OWN=22:00 ;;   # 06:07 / 07:07 Taipei -> 06:00 slot
  04:37|05:37) OWN=04:30 ;;   # 12:37 / 13:37 Taipei -> 12:30 slot
  11:07|12:07) OWN=11:00 ;;   # 19:07 / 20:07 Taipei -> 19:00 slot
esac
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
