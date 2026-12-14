#!/usr/bin/env bash

source "$(dirname -- "${BASH_SOURCE[0]}")/../Kernel/unity.sh"
source "$(dirname -- "${BASH_SOURCE[0]}")/../Kernel/str.sh"

test_length()        { assert_eq 13 "$(str_length "Hello, world!")"; }
test_length_empty()  { assert_eq 0 "$(str_length "")"; }
test_upper()         { assert_eq "HELLO, WORLD!" "$(str_upper "Hello, world!")"; }
test_lower()         { assert_eq "hello, world!" "$(str_lower "Hello, world!")"; }

test_trim()          { assert_eq "a  b" "$(str_trim $'  \t a  b \n ')"; }
test_trim_none()     { assert_eq "ab" "$(str_trim ab)"; }
test_trim_blank()    { assert_eq "" "$(str_trim "   ")"; }

test_is_empty()      { assert_ok str_is_empty ""; }
test_not_empty()     { assert_fail str_is_empty " "; }

test_starts_with()   { assert_ok str_starts_with "foobar" foo; }
test_starts_no()     { assert_fail str_starts_with "foobar" bar; }
test_starts_empty()  { assert_ok str_starts_with "foobar" ""; }
test_ends_with()     { assert_ok str_ends_with "foobar" bar; }
test_ends_no()       { assert_fail str_ends_with "foobar" foo; }
test_contains()      { assert_ok str_contains "foobar" oba; }
test_contains_no()   { assert_fail str_contains "foobar" baz; }
test_glob_literal()  { assert_fail str_contains "foobar" "o*r"; }

test_last_index()    { assert_eq 8 "$(str_last_index "foo bar foo" foo)"; }
test_last_index_one(){ assert_eq 3 "$(str_last_index "foobar" bar)"; }
test_last_index_no() { assert_eq -1 "$(str_last_index "foobar" baz)"; }
test_last_index_empty() { assert_eq 6 "$(str_last_index "foobar" "")"; }

test_replace()       { assert_eq "bXr bXz" "$(str_replace "bar baz" a X)"; }
test_replace_none()  { assert_eq "abc" "$(str_replace abc "" X)"; }
test_replace_delete(){ assert_eq "bz" "$(str_replace "baz" a "")"; }
test_replace_glob()  { assert_eq "a*c" "$(str_replace "a*c" "?" X)"; }

test_index()         { assert_eq 4 "$(str_index "foo bar foo" bar)"; }
test_index_first()   { assert_eq 0 "$(str_index "foo bar foo" foo)"; }
test_index_no()      { assert_eq -1 "$(str_index "foobar" baz)"; }
test_index_empty()   { assert_eq 0 "$(str_index "foobar" "")"; }

test_count()         { assert_eq 2 "$(str_count "foo bar foo" foo)"; }
test_count_overlap() { assert_eq 1 "$(str_count "aaa" aa)"; }
test_count_none()    { assert_eq 0 "$(str_count "foobar" baz)"; }
test_count_empty()   { assert_eq 0 "$(str_count "foobar" "")"; }

test_slice_len()     { assert_eq ell "$(str_slice hello 1 3)"; }
test_slice_rest()    { assert_eq llo "$(str_slice hello 2)"; }
test_slice_neg()     { assert_eq llo "$(str_slice hello -3)"; }
test_slice_neg_len() { assert_eq ll "$(str_slice hello -3 2)"; }

test_repeat()        { assert_eq ababab "$(str_repeat ab 3)"; }
test_repeat_zero()   { assert_eq "" "$(str_repeat ab 0)"; }

test_join()          { assert_eq "a, b, c" "$(str_join ", " a b c)"; }
test_join_one()      { assert_eq a "$(str_join , a)"; }
test_join_none()     { assert_eq "" "$(str_join ,)"; }
test_join_spaces()   { assert_eq "a b|c" "$(str_join "|" "a b" c)"; }

test_split()         { assert_eq $'a\nb\nc' "$(str_split "a,b,c" ,)"; }
test_split_multi()   { assert_eq $'a\nb' "$(str_split "a::b" ::)"; }
test_split_edges()   { local -a a; mapfile -t a < <(str_split ",a," ,); assert_eq 3 "${#a[@]}"; assert_eq "" "${a[0]}${a[2]}"; assert_eq a "${a[1]}"; }
test_split_no_sep()  { assert_eq abc "$(str_split abc "")"; }
test_split_array()   { local -a a; mapfile -t a < <(str_split "x y,z" ,); assert_eq 2 "${#a[@]}"; assert_eq "x y" "${a[0]}"; }

test_pad_left()      { assert_eq "   42" "$(str_pad_left 42 5)"; }
test_pad_left_char() { assert_eq "00042" "$(str_pad_left 42 5 0)"; }
test_pad_right()     { assert_eq "ab   " "$(str_pad_right ab 5)"; }
test_pad_short()     { assert_eq abcdef "$(str_pad_left abcdef 3)"; }

test_reverse()       { assert_eq olleh "$(str_reverse hello)"; }
test_reverse_empty() { assert_eq "" "$(str_reverse "")"; }
test_reverse_space() { assert_eq "b a" "$(str_reverse "a b")"; }
test_capitalize()    { assert_eq Hello "$(str_capitalize hello)"; }
test_capitalize_rest()  { assert_eq "HELLO wORLD" "$(str_capitalize "hELLO wORLD")"; }
test_capitalize_empty() { assert_eq "" "$(str_capitalize "")"; }

test_match()         { assert_eq 2026 "$(str_match "built 2026-12-10" '[0-9]{4}')"; }
test_match_group()   { assert_eq 12 "$(str_match "built 2026-12-10" '([0-9]+)-([0-9]+)-([0-9]+)' 2)"; }
test_match_anchor()  { assert_fail str_match "xabc" '^abc'; }
test_match_alt()     { assert_eq dog "$(str_match "hotdog" 'cat|dog')"; }
test_match_space()   { assert_eq "a b" "$(str_match "xa by" 'a b')"; }
test_match_none()    { assert_fail str_match "abc" '[0-9]+'; }
test_match_unset()   { assert_eq "" "$(str_match "ac" 'a(b)?c' 1)"; }
test_match_invalid() { assert_fail str_match "abc" '(' 2>/dev/null; }

unity_run
