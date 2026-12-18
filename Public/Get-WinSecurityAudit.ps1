function Get-WinSecurityAudit {
    <#
    .SYNOPSIS
        Memindai status Windows Defender Firewall dan Windows Event Log (24 jam terakhir).
    #>
    [CmdletBinding()]
    param(
        [int]$HoursBack = 24
    )

    # Cek status Windows Firewall (Domain, Private, Public)
    $firewallProfiles = Get-NetFirewallProfile -ErrorAction SilentlyContinue | ForEach-Object {
        [PSCustomObject]@{
            Profile = $_.Name
            Enabled = [bool]$_.Enabled
        }
    }

    # Hitung event Critical & Error di System Log dalam X jam terakhir (read-only)
    $startTime = (Get-Date).AddHours(-$HoursBack)
    $criticalErrors = @(Get-WinEvent -FilterHashtable @{
        LogName   = 'System'
        Level     = @(1, 2) # 1 = Critical, 2 = Error
        StartTime = $startTime
    } -ErrorAction SilentlyContinue)

    $recentEvents = $criticalErrors | Select-Object -First 5 | ForEach-Object {
        [PSCustomObject]@{
            TimeCreated = $_.TimeCreated.ToString("yyyy-MM-dd HH:mm:ss")
            Id          = $_.Id
            Provider    = $_.ProviderName
            Message     = ($_.Message -split "`r?`n")[0]
        }
    }

    [PSCustomObject]@{
        ScannedWindowHours = $HoursBack
        FirewallProfiles   = $firewallProfiles
        SystemErrorCount   = $criticalErrors.Count
        TopRecentErrors    = $recentEvents
    }
}
