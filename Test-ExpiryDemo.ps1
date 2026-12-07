#requires -Version 5.1
# Runs the public entry point with the same fixture a reviewer downloads.
$ErrorActionPreference = 'Stop'
$scriptPath = Join-Path $PSScriptRoot 'Get-ADAccountExpiryReport.ps1'
$rows = @(& $scriptPath -Demo)

$expected = @(
    [pscustomobject]@{ Name = 'demo.ext01'; Enabled = $true;  Date = '2026-12-01T00:00:00.0000000Z'; Finding = 'Expired' }
    [pscustomobject]@{ Name = 'demo.ext02'; Enabled = $true;  Date = '2026-12-12T00:00:00.0000000Z'; Finding = 'ExpiringSoon' }
    [pscustomobject]@{ Name = 'demo.ext03'; Enabled = $true;  Date = '2026-12-31T00:00:00.0000000Z'; Finding = 'ExpiringSoon' }
    [pscustomobject]@{ Name = 'demo.ext04'; Enabled = $true;  Date = '2027-01-01T00:00:00.0000000Z'; Finding = 'BeyondWindow' }
    [pscustomobject]@{ Name = 'demo.ext05'; Enabled = $true;  Date = $null;                          Finding = 'NoExpirySet' }
    [pscustomobject]@{ Name = 'demo.ext06'; Enabled = $false; Date = $null;                          Finding = 'NoExpirySet' }
)

if ($rows.Count -ne $expected.Count) {
    throw "Expected $($expected.Count) rows. Got $($rows.Count)."
}
foreach ($case in $expected) {
    $matches = @($rows | Where-Object SamAccountName -eq $case.Name)
    if ($matches.Count -ne 1) {
        throw "Expected one row for $($case.Name). Got $($matches.Count)."
    }
    $row = $matches[0]
    if ($row.Enabled -isnot [bool] -or $row.Enabled -ne $case.Enabled -or
        $row.ExpiresUtc -ne $case.Date -or $row.Finding -ne $case.Finding -or
        $row.AsOfUtc -ne '2026-12-01T00:00:00.0000000Z') {
        throw "Unexpected result for $($case.Name). $($row | ConvertTo-Json -Compress)"
    }
}

$week = @(& $scriptPath -Demo -DaysAhead 7)
$moved = @($week | Where-Object { $_.SamAccountName -in 'demo.ext02', 'demo.ext03' -and $_.Finding -eq 'BeyondWindow' })
if ($week.Count -ne $expected.Count -or $moved.Count -ne 2) {
    throw 'The seven-day window did not reclassify both December expiries.'
}

$rows | Format-Table SamAccountName, Enabled, ExpiresUtc, Finding -AutoSize | Out-Host
'PASS: six demo accounts and the seven-day review window.'
