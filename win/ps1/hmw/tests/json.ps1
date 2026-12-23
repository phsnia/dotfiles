. "$PSScriptRoot\..\kernel\unity.ps1"
. "$PSScriptRoot\..\kernel\json.ps1"

$doc = '{"name":"VxNg","n":5432,"on":true,"v":null,"a":[10,{"c":"deep"},"x"],"one":[1],"empty":[],"msg":"hi\nyou"}'

function test_get {
    assert_eq VxNg (json_get $doc name); assert_eq 5432 (json_get $doc n); assert_eq true (json_get $doc on)
    assert_eq null (json_get $doc v); assert_eq deep (json_get $doc 'a[1].c'); assert_eq x (json_get $doc a.2)
    assert_eq '{"c":"deep"}' (json_get $doc 'a[1]'); assert_eq "hi`nyou" (json_get $doc msg)
    assert_eq '[1]' (json_get $doc one); assert_eq '[]' (json_get $doc empty)
    assert_eq '[1,2]' (json_get ' [1, 2] ' ''); assert_eq 2 (json_get '[1,2]' '[1]')
}
function test_type {
    assert_eq string (json_type $doc name); assert_eq number (json_type $doc n); assert_eq boolean (json_type $doc on)
    assert_eq null (json_type $doc v); assert_eq array (json_type $doc one); assert_eq object (json_type $doc '')
}
function test_errors {
    assert_fail { json_get $doc 'a[9]' }; assert_fail { json_get $doc a.q }; assert_fail { json_get $doc n.k }
    assert_fail { json_get '{"a": }' a }
}

if (-not (unity_run)) { exit 1 }
