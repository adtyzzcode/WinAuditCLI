BeforeAll {
    $ModulePath = Resolve-Path "$PSScriptRoot\..\WinAuditCLI.psd1"
    Import-Module $ModulePath -Force
}

Describe "WinAuditCLI Module Tests" {
    It "Mengekspor ketiga fungsi publik utama" {
        $commands = Get-Command -Module WinAuditCLI
        $commands.Name | Should -Contain "Get-WinSystemHealth"
        $commands.Name | Should -Contain "Get-WinSecurityAudit"
        $commands.Name | Should -Contain "Invoke-WinAudit"
    }

    It "Get-WinSystemHealth mengembalikan metrik OS, RAM, dan Disk yang valid" {
        $health = Get-WinSystemHealth
        $health.ComputerName | Should -Not -BeNullOrEmpty
        $health.RAMTotalGB | Should -BeGreaterThan 0
        $health.RAMUsedPct | Should -BeGreaterOrEqual 0
        $health.RAMUsedPct | Should -BeLessOrEqual 100
        $health.Disks.Count | Should -BeGreaterThan 0
    }

    It "Get-WinSecurityAudit memindai profil Firewall dan Event Log" {
        $sec = Get-WinSecurityAudit -HoursBack 1
        $sec.FirewallProfiles.Count | Should -BeGreaterThan 0
        $sec.SystemErrorCount | Should -BeGreaterOrEqual 0
    }

    It "Invoke-WinAudit menghasilkan skor antara 0-100 dan mengekspor JSON" {
        $testOut = Join-Path $TestDrive "AuditOut"
        $res = Invoke-WinAudit -ExportFormat JSON -OutputDir $testOut
        $res.AuditScore | Should -BeGreaterOrEqual 0
        $res.AuditScore | Should -BeLessOrEqual 100
        (Get-ChildItem -Path $testOut -Filter "*.json").Count | Should -Be 1
    }
}
