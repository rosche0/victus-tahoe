$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot

Get-ChildItem -LiteralPath $PSScriptRoot -Filter '*.ps1' -File | ForEach-Object {
    $tokens = $null
    $errors = $null
    $null = [System.Management.Automation.Language.Parser]::ParseFile($_.FullName, [ref]$tokens, [ref]$errors)
    if ($errors) {
        throw "PowerShell syntax in $($_.Name): $($errors -join [Environment]::NewLine)"
    }
}

$profile = Get-Content -LiteralPath (Join-Path $project 'profilo.json') -Raw | ConvertFrom-Json
foreach ($key in 'gpuNvidia', 'gpuIntel', 'wifi', 'bluetooth', 'ethernet') {
    $target = $profile.$key
    if ($target.vendor -notmatch '^[0-9A-F]{4}$' -or $target.device -notmatch '^[0-9A-F]{4}$') {
        throw "Invalid vendor or device ID in profilo.json entry $key."
    }
}

$fixtureDirectory = Join-Path $project 'fixtures/video'
$expected = @('av1.mp4', 'h264.mp4', 'hevc.mp4')
$seen = @{}
foreach ($line in Get-Content -LiteralPath (Join-Path $fixtureDirectory 'SHA256SUMS')) {
    if ($line -notmatch '^([0-9a-f]{64})  ([a-z0-9]+\.mp4)$') {
        throw 'Invalid SHA256SUMS entry.'
    }
    $hash = $Matches[1]
    $name = $Matches[2]
    if ($name -notin $expected -or $seen.ContainsKey($name)) {
        throw "Unexpected or repeated video fixture $name."
    }
    if ((Get-FileHash -LiteralPath (Join-Path $fixtureDirectory $name) -Algorithm SHA256).Hash -ne $hash) {
        throw "Incorrect checksum for $name."
    }
    $seen[$name] = $true
}
if ($seen.Count -ne $expected.Count) {
    throw 'Missing video fixture in SHA256SUMS.'
}
Write-Output 'PowerShell syntax, hardware profile and three video fixtures verified.'
