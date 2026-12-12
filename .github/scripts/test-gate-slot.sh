#!/usr/bin/env bash
# Tests for gate-slot.sh. Run: bash .github/scripts/test-gate-slot.sh
set -euo pipefail
DIR=$(cd "$(dirname "$0")" && pwd)
fail=0
check() { # now_utc cron_hh:mm expected_slot_utc note
  local got; got=$(date -u -d "@$(bash "$DIR/gate-slot.sh" "$(date -u -d "$1" +%s)" "$2")" +%FT%H:%MZ)
  if [ "$got" = "$3" ]; then echo "ok   $1 cron $2 -> $got  ($4)"; else echo "FAIL $1 cron $2 -> $got, expected $3  ($4)"; fail=1; fi
}
check "2026-12-04 10:53Z" "22:00" "2026-12-04T04:30Z" "run 47320128478: 22:00 cron 12h53m late -> 12:30 Taipei slot, not the next 06:00"
check "2026-12-04 19:37Z" "11:00" "2026-12-04T11:00Z" "run 47410230800: 11:00 cron 8h37m late"
check "2026-12-04 21:17Z" "22:00" "2026-12-04T22:00Z" "22:00 cron 43 min early -> its own upcoming slot"
check "2026-12-04 22:38Z" "22:00" "2026-12-04T22:00Z" "on time-ish after the slot"
check "2026-12-05 00:10Z" "22:00" "2026-12-04T22:00Z" "after midnight UTC -> previous day's 22:00 slot"
check "2026-12-05 03:00Z" "22:00" "2026-12-04T22:00Z" "late 22:00 cron before 04:30-1h"
check "2026-12-05 03:45Z" "04:30" "2026-12-05T04:30Z" "45 min early for 04:30"
check "2026-12-05 05:26Z" "04:30" "2026-12-05T04:30Z" "04:30 cron 56 min late"
check "2026-12-05 09:59Z" "11:00" "2026-12-05T04:30Z" "11:00 cron 61 min early -> previous passed slot"
check "2026-12-05 10:00Z" "11:00" "2026-12-05T11:00Z" "exactly 1 h early for 11:00"
check "2026-12-05 04:30Z" "04:30" "2026-12-05T04:30Z" "exactly on the slot"
check "2027-01-01 01:00Z" "22:00" "2026-12-31T22:00Z" "year boundary"
check "2026-12-05 10:30Z" "04:30" "2026-12-05T04:30Z" "late 04:30 cron near 11:00 never claims the 11:00 slot early"
check "2026-12-05 10:53Z" "22:00" "2026-12-05T04:30Z" "late 22:00 cron near 11:00 -> 04:30"
check "2026-12-05 23:59Z" "11:00" "2026-12-05T22:00Z" "very late 11:00 cron after 22:00 -> 22:00 slot"
exit $fail
