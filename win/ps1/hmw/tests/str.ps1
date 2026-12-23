. "$PSScriptRoot\..\kernel\unity.ps1"
. "$PSScriptRoot\..\kernel\str.ps1"

function test_basic {
    assert_eq 13 (str_length 'Hello, world!'); assert_eq ABC (str_upper abc); assert_eq abc (str_lower ABC)
    assert_eq 'a  b' (str_trim "  `t a  b `n ")
}
function test_predicates {
    assert_ok { str_is_empty '' }; assert_fail { str_is_empty ' ' }
    assert_ok { str_starts_with foobar foo }; assert_fail { str_starts_with foobar FOO }
    assert_ok { str_ends_with foobar bar }; assert_fail { str_contains foobar 'o*r' }
}
function test_index {
    assert_eq 4 (str_index 'foo bar foo' bar); assert_eq -1 (str_index foobar baz); assert_eq 0 (str_index foobar '')
    assert_eq 8 (str_last_index 'foo bar foo' foo); assert_eq 6 (str_last_index foobar '')
}
function test_replace_count {
    assert_eq 'bXr bXz' (str_replace 'bar baz' a X); assert_eq abc (str_replace abc '' X)
    assert_eq 1 (str_count aaa aa); assert_eq 0 (str_count foobar '')
}
function test_slice {
    assert_eq ell (str_slice hello 1 3); assert_eq llo (str_slice hello -3); assert_eq '' (str_slice hello 9)
    assert_eq '' (str_slice hello -9); assert_eq lo (str_slice hello 3 99)
}
function test_build {
    assert_eq ababab (str_repeat ab 3); assert_eq 'a,b c' (str_join ',' a 'b c'); assert_eq '' (str_join ',')
    assert_eq 3 @(str_split 'a::b::' '::').Count; assert_eq 'a b' (str_split 'a b' '')
    assert_eq 007 (str_pad_left 7 3 0); assert_eq 'ab..' (str_pad_right ab 4 '.')
    assert_eq cba (str_reverse abc); assert_eq Abc (str_capitalize abc)
}
function test_match {
    assert_eq 42 (str_match 'id=42' '\d+'); assert_eq id (str_match 'id=42' '(\w+)=' 1)
    assert_eq '' (str_match abc '\d')
}

if (-not (unity_run)) { exit 1 }
