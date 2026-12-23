# /// Network ///

##
# @brief Print the raw HTTP/1.0 response of a GET request.
# @param HostName Host name.
# @param Path Request path.
# @param Port TCP port.
##
function http_get([string]$HostName = 'example.com', [string]$Path = '/', [int]$Port = 80) {
    $client = New-Object Net.Sockets.TcpClient
    try {
        $client.Connect($HostName, $Port)
        $client.ReceiveTimeout = 10000
        $stream = $client.GetStream()
        $req = [Text.Encoding]::ASCII.GetBytes("GET $Path HTTP/1.0`r`nHost: $HostName`r`n`r`n")
        $stream.Write($req, 0, $req.Length)
        (New-Object IO.StreamReader($stream)).ReadToEnd()
    } finally { $client.Close() }
}
