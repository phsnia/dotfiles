#!/usr/bin/env bash

source "$(dirname -- "${BASH_SOURCE[0]}")/../Kernel/unity.sh"
source "$(dirname -- "${BASH_SOURCE[0]}")/../Kernel/json.sh"

test_string()      { assert_eq foo "$(json_get '{"name":"foo","count":42}' name)"; }
test_number()      { assert_eq 42 "$(json_get '{"name":"foo","count":42}' count)"; }
test_bool_ws()     { assert_eq true "$(json_get '{"x": true, "y": null }' x)"; }
test_null_ws()     { assert_eq null "$(json_get '{"x": true, "y": null }' y)"; }
test_escape()      { assert_eq 'he said "hi"' "$(json_get '{"m":"he said \"hi\""}' m)"; }
test_missing_key() { assert_fail json_get '{"a":1}' b 2>/dev/null; }
test_not_object()  { assert_fail json_get '[1]' a 2>/dev/null; }

unity_run
