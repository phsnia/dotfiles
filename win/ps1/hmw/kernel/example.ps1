# Fetch two mock API endpoints at the same time and time the run.
#   powershell -ExecutionPolicy Bypass -File example.ps1

. "$PSScriptRoot\time.ps1"
. "$PSScriptRoot\json.ps1"

$api = if ($env:API) { $env:API } else { 'https://jsonplaceholder.typicode.com' }
Add-Type -AssemblyName System.Net.Http
$client = New-Object Net.Http.HttpClient
$client.Timeout = [TimeSpan]::FromSeconds(10)
try {
    $start = time_ms
    $post = $client.GetStringAsync("$api/posts/1")
    $user = $client.GetStringAsync("$api/users/1")
    "post title: $(json_get $post.GetAwaiter().GetResult() title)"
    "user name:  $(json_get $user.GetAwaiter().GetResult() name)"
    "total $((time_ms) - $start)ms"
} finally { $client.Dispose() }
