function Invoke-WinAudit {
    <#
    .SYNOPSIS
        Menjalankan audit sistem dan keamanan Windows secara menyeluruh serta mengekspor laporan.
    .PARAMETER ExportFormat
        Format ekspor laporan: JSON, CSV, atau All (default: All).
    .PARAMETER OutputDir
        Direktori tujuan penyimpanan laporan (default: .\Output).
    #>
    [CmdletBinding()]
    param(
        [ValidateSet("JSON", "CSV", "All")]
        [string]$ExportFormat = "All",

        [string]$OutputDir = ".\Output"
    )

    Write-Host "`n=== MEMULAI AUDIT SISTEM WINDOWS ($env:COMPUTERNAME) ===" -ForegroundColor Cyan

    $health   = Get-WinSystemHealth
    $security = Get-WinSecurityAudit

    # Kalkulasi Audit Score sederhana (mulai dari 100)
    $score = 100
    $notes = @()

    if ($health.RAMUsedPct -gt 85) {
        $score -= 15
        $notes += "Peringatan: Penggunaan RAM tinggi ($($health.RAMUsedPct)%)"
    }
    foreach ($d in $health.Disks) {
        if ($d.UsedPercent -gt 90) {
            $score -= 15
            $notes += "Peringatan: Kapasitas Disk $($d.Drive) hampir penuh ($($d.UsedPercent)%)"
        }
    }
    foreach ($fw in $security.FirewallProfiles) {
        if (-not $fw.Enabled) {
            $score -= 15
            $notes += "Peringatan: Firewall profil $($fw.Profile) tidak aktif"
        }
    }
    if ($security.SystemErrorCount -gt 10) {
        $score -= 10
        $notes += "Info: Ditemukan $($security.SystemErrorCount) System Error dalam 24 jam terakhir"
    }
    if ($notes.Count -eq 0) {
        $notes += "Semua parameter kesehatan sistem dan keamanan dalam kondisi optimal."
    }

    $score = [math]::Max(0, $score)

    $report = [PSCustomObject]@{
        AuditTimestamp = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
        AuditScore     = $score
        Recommendations = $notes
        SystemHealth   = $health
        SecurityAudit  = $security
    }

    # Pastikan folder Output ada
    if (-not (Test-Path $OutputDir)) {
        New-Item -Path $OutputDir -ItemType Directory -Force | Out-Null
    }

    $stamp = (Get-Date).ToString("yyyyMMdd_HHmmss")

    if ($ExportFormat -in @("JSON", "All")) {
        $jsonPath = Join-Path $OutputDir "WinAudit_$stamp.json"
        $report | ConvertTo-Json -Depth 5 | Set-Content -Path $jsonPath -Encoding UTF8
        Write-Host "[OK] Laporan JSON tersimpan di : $jsonPath" -ForegroundColor Green
    }

    if ($ExportFormat -in @("CSV", "All")) {
        $csvPath = Join-Path $OutputDir "WinAudit_Summary_$stamp.csv"
        [PSCustomObject]@{
            Timestamp        = $report.AuditTimestamp
            ComputerName     = $health.ComputerName
            OSVersion        = $health.OSVersion
            AuditScore       = $score
            RAMUsedPct       = $health.RAMUsedPct
            SystemErrorCount = $security.SystemErrorCount
            Notes            = ($notes -join " | ")
        } | Export-Csv -Path $csvPath -NoTypeInformation -Encoding UTF8
        Write-Host "[OK] Ringkasan CSV tersimpan di: $csvPath" -ForegroundColor Green
    }

    Write-Host "`nSkor Audit Sistem: $score / 100" -ForegroundColor Yellow
    $notes | ForEach-Object { Write-Host " - $_" -ForegroundColor Gray }

    return $report
}
