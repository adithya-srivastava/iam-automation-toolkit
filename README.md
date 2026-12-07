# IAM Automation Toolkit

A PowerShell toolkit for identity and access management (IAM). The first tool helps an IAM analyst review Active Directory (AD) account expiry before deciding which account owners to contact.

## AD account expiry review

A contractor access review starts with two questions. Is the account enabled? When does its directory expiry take effect? Those values can change independently. This report shows both for each account in a review list.

### Run the offline demo

Open PowerShell in the project folder and run the commands below. The demo reads six fictional accounts from the included CSV and works with Windows PowerShell 5.1 or PowerShell 7.

```powershell
.\Get-ADAccountExpiryReport.ps1 -Demo | Format-Table SamAccountName, Enabled, ExpiresUtc, Finding -AutoSize
.\Test-ExpiryDemo.ps1
```

The demo uses 1 December 2026 at 00:00 UTC as its review time and a 30-day window. The fixed clock makes these results reproducible.

| Account | Enabled | Expiry in UTC | Finding |
| --- | --- | --- | --- |
| demo.ext01 | True | 1 Dec 2026 00:00 | Expired |
| demo.ext02 | True | 12 Dec 2026 00:00 | ExpiringSoon |
| demo.ext03 | True | 31 Dec 2026 00:00 | ExpiringSoon |
| demo.ext04 | True | 1 Jan 2027 00:00 | BeyondWindow |
| demo.ext05 | True | None set | NoExpirySet |
| demo.ext06 | False | None set | NoExpirySet |

**How to read the report.** The expiry for `demo.ext01` has taken effect even though its enabled flag is still true. For `demo.ext02`, an analyst can confirm the approved end date with the sponsor before the account expires. For `demo.ext05`, the next question is whether the account is supposed to have a time limit. The report provides directory evidence for that decision.

### Review named accounts in AD

Use Windows PowerShell 5.1 or PowerShell ISE with the ActiveDirectory module and permission to read the named accounts in the current domain. Replace the fictional names below with the authorised review list.

```powershell
$accounts = 'lab.ext01', 'lab.ext02'
$report = .\Get-ADAccountExpiryReport.ps1 -SamAccountName $accounts -DaysAhead 14
$report | Format-Table SamAccountName, Enabled, ExpiresUtc, Finding -AutoSize
```

The directory mode calls `Get-ADUser -Identity` for each supplied sAMAccountName using the current session's credentials. It takes one UTC timestamp for the full review and returns one PowerShell object per requested name. The script only reads directory data. Keep live reports in your approved internal location. The public examples use fictional records.

### What the checks cover

- Expiry at or before the review time is `Expired`. A future expiry at or before the end of the window is `ExpiringSoon`.
- AD stores `accountExpires` as a Windows FILETIME. Both documented values for "never expires" map to `NoExpirySet`. A missing or unreadable expiry is `ExpiryUnavailable`.
- A failed identity lookup produces a `LookupFailed` row and a warning. Other requested accounts still get reviewed.
- The demo test checks the six rows, both no-expiry values and the effect of shortening the window to seven days. The GitHub workflow runs the same checks in Windows PowerShell on a hosted Windows runner.

### References

- [Microsoft Learn | Get-ADUser](https://learn.microsoft.com/en-us/powershell/module/activedirectory/get-aduser)
- [Microsoft Learn | Account-Expires attribute](https://learn.microsoft.com/en-us/windows/win32/adschema/a-accountexpires)
