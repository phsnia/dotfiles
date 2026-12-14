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

N='{"a": {"b": [10, {"c": "deep"}, "x"], "s": "has } and ] and \"q\""}, "z": 1}'
test_nested()       { assert_eq deep "$(json_get "$N" a.b[1].c)"; }
test_index()        { assert_eq 10 "$(json_get "$N" 'a.b[0]')"; }
test_index_str()    { assert_eq x "$(json_get "$N" a.b.2)"; }
test_after_nested() { assert_eq 1 "$(json_get "$N" z)"; }
test_skip_string()  { assert_eq 'has } and ] and "q"' "$(json_get "$N" a.s)"; }
test_raw_object()   { assert_eq '{"c": "deep"}' "$(json_get "$N" 'a.b[1]')"; }
test_raw_array()    { assert_eq '[10, {"c": "deep"}, "x"]' "$(json_get "$N" a.b)"; }
test_root()         { assert_eq '[1, 2]' "$(json_get ' [1, 2] ' '')"; }
test_missing_deep() { assert_fail json_get "$N" a.b[9] 2>/dev/null; }
test_missing_mid()  { assert_fail json_get "$N" a.q.c 2>/dev/null; }
test_through_scalar() { assert_fail json_get "$N" z.k 2>/dev/null; }
test_multiline()    { assert_eq 2 "$(json_get $'{\n  "a": [\n    1,\n    2\n  ]\n}' 'a[1]')"; }

test_empty_path()    { assert_eq "$N" "$(json_get "$N" "")"; }

DOC='{
    "name": "VxNg",
    "version": "1.0.0",
    "enabled": true,
    "debug": false,
    "value": null,
    "database": {
        "host": "localhost",
        "port": 5432
    },
    "servers": [
        {"name": "dev"},
        {"name": "production"}
    ],
    "message": "hello\nworld"
}'

test_doc_string()  { assert_eq VxNg "$(json_get "$DOC" name)"; }
test_doc_number()  { assert_eq 5432 "$(json_get "$DOC" database.port)"; }
test_doc_bool()    { assert_eq true "$(json_get "$DOC" enabled)"; }
test_doc_null()    { assert_eq null "$(json_get "$DOC" value)"; }
test_doc_array()   { assert_eq production "$(json_get "$DOC" 'servers[1].name')"; }
test_doc_newline() { assert_eq $'hello\nworld' "$(json_get "$DOC" message)"; }

test_type_string()  { assert_eq string  "$(json_type "$DOC" name)"; }
test_type_number()  { assert_eq number  "$(json_type "$DOC" database.port)"; }
test_type_bool()    { assert_eq boolean "$(json_type "$DOC" debug)"; }
test_type_null()    { assert_eq null    "$(json_type "$DOC" value)"; }
test_type_object()  { assert_eq object  "$(json_type "$DOC" database)"; }
test_type_array()   { assert_eq array   "$(json_type "$DOC" servers)"; }
test_type_nested()  { assert_eq string  "$(json_type "$DOC" 'servers[0].name')"; }
test_type_root()    { assert_eq object  "$(json_type "$DOC" '')"; }
test_type_negative() { assert_eq number "$(json_type '{"n": -1.5e3}' n)"; }
test_type_missing() { assert_fail json_type "$DOC" nope 2>/dev/null; }
test_type_invalid() { assert_fail json_type '{"a": }' a 2>/dev/null; }

unity_run
