Describe "WinAuditCLI Module Tests" {
    BeforeAll {
        $ModulePath = Resolve-Path "$PSScriptRoot\..\WinAuditCLI.psd1"
        Import-Module $ModulePath -Force
    }

    It "Mengekspor ketiga fungsi publik utama" {
        $commands = Get-Command -Module WinAuditCLI
        ($commands.Name -contains "Get-WinSystemHealth") | Should Be $true
        ($commands.Name -contains "Get-WinSecurityAudit") | Should Be $true
        ($commands.Name -contains "Invoke-WinAudit") | Should Be $true
    }

    It "Get-WinSystemHealth mengembalikan metrik OS, RAM, dan Disk yang valid" {
        $health = Get-WinSystemHealth
        $health.ComputerName | Should Not BeNullOrEmpty
        $health.RAMTotalGB | Should BeGreaterThan 0
        $health.RAMUsedPct | Should Not BeLessThan 0
        $health.RAMUsedPct | Should Not BeGreaterThan 100
        @($health.Disks).Count | Should BeGreaterThan 0
    }

    It "Get-WinSecurityAudit memindai profil Firewall dan Event Log" {
        $sec = Get-WinSecurityAudit -HoursBack 1
        @($sec.FirewallProfiles).Count | Should BeGreaterThan 0
        $sec.SystemErrorCount | Should Not BeLessThan 0
    }

    It "Invoke-WinAudit menghasilkan skor antara 0-100 dan mengekspor JSON" {
        $testOut = Join-Path $TestDrive "AuditOut"
        $res = Invoke-WinAudit -ExportFormat JSON -OutputDir $testOut
        $res.AuditScore | Should Not BeLessThan 0
        $res.AuditScore | Should Not BeGreaterThan 100
        @(Get-ChildItem -Path $testOut -Filter "*.json").Count | Should Be 1
    }
}
