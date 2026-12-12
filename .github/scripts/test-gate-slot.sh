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
# Off-peak backup crons -> their own slot
check "2026-12-05 22:09Z" "22:07" "2026-12-05T22:00Z" "06:07 backup on time -> 06:00 slot"
check "2026-12-05 21:30Z" "22:07" "2026-12-05T22:00Z" "06:07 backup 37 min early -> its own 06:00 slot"
check "2026-12-05 23:40Z" "22:07" "2026-12-05T22:00Z" "06:07 backup late -> 06:00 slot"
check "2026-12-05 23:10Z" "23:07" "2026-12-05T22:00Z" "07:07 backup on time -> 06:00 slot"
check "2026-12-05 22:20Z" "23:07" "2026-12-05T22:00Z" "07:07 backup 47 min early (after slot) -> 06:00 slot"
check "2026-12-05 21:40Z" "23:07" "2026-12-05T22:00Z" "07:07 backup early, before slot -> 06:00 slot"
check "2026-12-06 04:00Z" "23:07" "2026-12-05T22:00Z" "07:07 backup late, before next slot-1h -> 06:00 slot"
check "2026-12-06 05:00Z" "22:07" "2026-12-06T04:30Z" "very late 06:07 backup counts toward the 12:30 slot"
check "2026-12-06 04:39Z" "04:37" "2026-12-06T04:30Z" "12:37 backup on time -> 12:30 slot"
check "2026-12-06 03:50Z" "04:37" "2026-12-06T04:30Z" "12:37 backup 47 min early -> 12:30 slot"
check "2026-12-06 05:40Z" "05:37" "2026-12-06T04:30Z" "13:37 backup on time -> 12:30 slot"
check "2026-12-06 04:50Z" "05:37" "2026-12-06T04:30Z" "13:37 backup early -> 12:30 slot"
check "2026-12-06 03:40Z" "05:37" "2026-12-06T04:30Z" "13:37 backup ~2h early -> 12:30 slot"
check "2026-12-06 11:09Z" "11:07" "2026-12-06T11:00Z" "19:07 backup on time -> 19:00 slot"
check "2026-12-06 10:30Z" "11:07" "2026-12-06T11:00Z" "19:07 backup 37 min early -> 19:00 slot"
check "2026-12-06 12:10Z" "12:07" "2026-12-06T11:00Z" "20:07 backup on time -> 19:00 slot"
check "2026-12-06 10:40Z" "12:07" "2026-12-06T11:00Z" "20:07 backup early, before slot -> 19:00 slot"
check "2026-12-06 21:00Z" "12:07" "2026-12-06T11:00Z" "20:07 backup very late -> 19:00 slot"
check "2026-12-06 21:30Z" "12:07" "2026-12-06T11:00Z" "20:07 backup late, next 06:00 slot 30 min ahead -> stays 19:00 slot (never claims the next slot early)"
exit $fail
