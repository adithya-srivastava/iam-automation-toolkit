#requires -Version 5.1
<#
.SYNOPSIS
    Reviews account expiry and the enabled flag for named Active Directory users.
.EXAMPLE
    .\Get-ADAccountExpiryReport.ps1 -Demo
.EXAMPLE
    .\Get-ADAccountExpiryReport.ps1 -SamAccountName 'lab.ext01', 'lab.ext02' -DaysAhead 14
#>
[CmdletBinding(DefaultParameterSetName = 'Demo')]
param(
    [Parameter(ParameterSetName = 'Demo')]
    [switch]$Demo,

    [Parameter(Mandatory = $true, ParameterSetName = 'Directory')]
    [ValidateNotNullOrEmpty()]
    [string[]]$SamAccountName,

    [ValidateRange(1, 365)]
    [int]$DaysAhead = 30
)

function New-ExpiryReportRow {
    param([string]$Name, $Account, [datetime]$ReviewTime, [datetime]$WindowEnd)

    $enabled = $null
    $expiresUtc = $null
    $finding = 'LookupFailed'

    if ($null -ne $Account) {
        if (-not [string]::IsNullOrWhiteSpace([string]$Account.Enabled)) {
            # CSV fields are strings. Casting the string 'False' to [bool] gives True.
            $enabled = [Convert]::ToBoolean($Account.Enabled)
        }

        $finding = 'ExpiryUnavailable'
        if (-not [string]::IsNullOrWhiteSpace([string]$Account.accountExpires)) {
            try {
                $fileTime = [long]$Account.accountExpires
                if ($fileTime -eq 0 -or $fileTime -eq [long]::MaxValue) {
                    $finding = 'NoExpirySet'
                }
                else {
                    $expires = [datetime]::FromFileTimeUtc($fileTime)
                    $expiresUtc = $expires.ToString('o')
                    if ($expires -le $ReviewTime) {
                        $finding = 'Expired'
                    }
                    elseif ($expires -le $WindowEnd) {
                        $finding = 'ExpiringSoon'
                    }
                    else {
                        $finding = 'BeyondWindow'
                    }
                }
            }
            catch {
                Write-Warning "Could not interpret accountExpires for '$Name'."
            }
        }
    }

    [pscustomobject]@{
        SamAccountName = $Name
        Enabled        = $enabled
        ExpiresUtc     = $expiresUtc
        Finding        = $finding
        AsOfUtc        = $ReviewTime.ToString('o')
    }
}

if ($PSCmdlet.ParameterSetName -eq 'Demo') {
    $asOfUtc = [datetime]::new(2026, 12, 1, 0, 0, 0, [DateTimeKind]::Utc)
    $windowEndUtc = $asOfUtc.AddDays($DaysAhead)
    $samples = Import-Csv -LiteralPath (Join-Path $PSScriptRoot 'demo-accounts.csv') -ErrorAction Stop
    foreach ($sample in $samples) {
        New-ExpiryReportRow -Name $sample.SamAccountName -Account $sample -ReviewTime $asOfUtc -WindowEnd $windowEndUtc
    }
    return
}

Import-Module ActiveDirectory -ErrorAction Stop
$asOfUtc = [datetime]::UtcNow
$windowEndUtc = $asOfUtc.AddDays($DaysAhead)
foreach ($name in $SamAccountName) {
    $account = $null
    try {
        $account = Get-ADUser -Identity $name -Properties accountExpires -ErrorAction Stop
    }
    catch {
        Write-Warning "Could not read '$name'. $($_.Exception.Message)"
    }
    New-ExpiryReportRow -Name $name -Account $account -ReviewTime $asOfUtc -WindowEnd $windowEndUtc
}
