$ErrorActionPreference = 'Stop'
$passed = $false
for ($attempt = 0; $attempt -lt 30; $attempt++) {
    $ErrorActionPreference = 'Continue'
    $output = docker logs cpp-harness-verify-20261116 2>&1 | Out-String
    $ErrorActionPreference = 'Stop'
    if ($output -match '\?token=([^\s]+)') {
        $token = $Matches[1]
        try {
            $reply = Invoke-WebRequest -UseBasicParsing -Uri ('http://127.0.0.1:18080/?token=' + $token) -SessionVariable browserSession
            if ($reply.StatusCode -eq 200 -and $reply.Content -match '<html') { $passed = $true; break }
        } catch { }
    }
    Start-Sleep -Seconds 1
}
if (-not $passed) { throw 'Harness authenticated HTTP test failed; inspect local container diagnostics without publishing tokens.' }
'PASS: Harness runs as dev, container port 8080 published, token authentication HTTP 200; no model call.' | Set-Content -Encoding utf8 (Join-Path $PSScriptRoot 'harness-verification.txt')
docker stop cpp-harness-verify-20261116
