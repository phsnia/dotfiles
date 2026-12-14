#!/usr/bin/env bash

source "$(dirname -- "${BASH_SOURCE[0]}")/../Kernel/unity.sh"
source "$(dirname -- "${BASH_SOURCE[0]}")/../Kernel/event.sh"

OUT=
_ev_a()     { OUT+="a:$*;"; }
_ev_b()     { OUT+="b:$*;"; }
_ev_count() { OUT=$#; }
_ev_fail()  { return 3; }

test_emit()          { event_on e _ev_a; event_emit e 1 2; assert_eq "a:1 2;" "$OUT"; }
test_order()         { event_on e _ev_a; event_on e _ev_b; event_emit e x; assert_eq "a:x;b:x;" "$OUT"; }
test_twice()         { event_on e _ev_a; event_on e _ev_a; event_emit e; assert_eq "a:;a:;" "$OUT"; }
test_args_spaces()   { event_on e _ev_count; event_emit e "x y" z; assert_eq 2 "$OUT"; }
test_independent()   { event_on e1 _ev_a; event_on e2 _ev_b; event_emit e2; assert_eq "b:;" "$OUT"; }
test_emit_unknown()  { assert_ok event_emit nope arg; assert_eq "" "$OUT"; }
test_emit_status()   { event_on e _ev_a; event_on e _ev_fail; assert_fail event_emit e; }

test_has()           { event_on e _ev_a; assert_ok event_has e; }
test_has_unknown()   { assert_fail event_has nope; }
test_has_strict()    { set -u; assert_fail event_has nope; }
test_emit_strict()   { set -u; assert_ok event_emit nope; }

test_clear()         { event_on e _ev_a; event_clear e; assert_fail event_has e; event_emit e; assert_eq "" "$OUT"; }
test_clear_keeps()   { event_on e1 _ev_a; event_on e2 _ev_b; event_clear e1; assert_ok event_has e2; }
test_clear_unknown() { assert_ok event_clear nope; }

test_on_empty_event()    { assert_fail event_on "" _ev_a; }
test_on_empty_callback() { assert_fail event_on e ""; }
test_on_no_args()        { assert_fail event_on; }

unity_run
