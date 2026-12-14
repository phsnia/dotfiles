#!/usr/bin/env bash

source "$(dirname -- "${BASH_SOURCE[0]}")/../Kernel/unity.sh"
source "$(dirname -- "${BASH_SOURCE[0]}")/../Kernel/time.sh"

test_now_numeric()    { [[ $(time_now) =~ ^[0-9]+$ ]]; }
test_now_matches()    { local d; d=$(( $(time_now) - $(date +%s) )); ((d >= -1 && d <= 1)); }
test_ms_digits()      { [[ $(time_ms) =~ ^[0-9]{13}$ ]]; }
test_ms_matches()     { local d; d=$(( $(time_ms) / 1000 - $(date +%s) )); ((d >= -1 && d <= 1)); }

test_format_epoch()   { export TZ=UTC; assert_eq "1970-01-02 00:00:00" "$(time_format '%Y-%m-%d %H:%M:%S' 86400)"; }
test_format_zone()    { export TZ=Asia/Ho_Chi_Minh; assert_eq "2023-11-15 05:13" "$(time_format '%Y-%m-%d %H:%M' 1700000000)"; }
test_format_now()     { [[ $(time_format %Y) =~ ^20[0-9]{2}$ ]]; }

test_since()          { local r; r=$(time_since $(( $(time_now) - 5 ))); ((r >= 5 && r <= 6)); }
test_since_zero()     { local r; r=$(time_since "$(time_now)"); ((r >= 0 && r <= 1)); }

test_human_zero()     { assert_eq 0s "$(time_human 0)"; }
test_human_seconds()  { assert_eq 59s "$(time_human 59)"; }
test_human_minute()   { assert_eq 1m "$(time_human 60)"; }
test_human_hour()     { assert_eq 1h "$(time_human 3600)"; }
test_human_day()      { assert_eq 1d "$(time_human 86400)"; }
test_human_mixed()    { assert_eq "1h 1m 1s" "$(time_human 3661)"; }
test_human_all()      { assert_eq "1d 1h 1m 1s" "$(time_human 90061)"; }
test_human_skip()     { assert_eq "2d 5s" "$(time_human 172805)"; }
test_human_big()      { assert_eq "30d 3h" "$(time_human 2602800)"; }

unity_run
