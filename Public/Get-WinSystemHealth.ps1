function Get-WinSystemHealth {
    <#
    .SYNOPSIS
        Mengambil metrik kesehatan sistem Windows (OS, CPU, RAM, Disk, dan Critical Services).
    .DESCRIPTION
        Membaca informasi perangkat keras dan sistem operasi secara read-only menggunakan CIM/WMI.
    .EXAMPLE
        Get-WinSystemHealth
    #>
    [CmdletBinding()]
    param()

    Write-Verbose "Mengumpulkan data OS, CPU, dan Memori..."

    # Informasi OS & Uptime
    $os = Get-CimInstance -ClassName Win32_OperatingSystem
    $uptime = (Get-Date) - $os.LastBootUpTime

    # Informasi CPU
    $cpu = Get-CimInstance -ClassName Win32_Processor | Select-Object -First 1

    # Kalkulasi Memori (RAM)
    $totalRamGB = [math]::Round($os.TotalVisibleMemorySize / 1MB, 2)
    $freeRamGB  = [math]::Round($os.FreePhysicalMemory / 1MB, 2)
    $usedRamGB  = [math]::Round($totalRamGB - $freeRamGB, 2)
    $ramPercent = [math]::Round(($usedRamGB / $totalRamGB) * 100, 1)

    # Informasi Partisi Disk Lokal (DriveType = 3 adalah Local Fixed Disk)
    $disks = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DriveType=3" | ForEach-Object {
        $sizeGB = [math]::Round($_.Size / 1GB, 2)
        $freeGB = [math]::Round($_.FreeSpace / 1GB, 2)
        $usedPercent = if ($sizeGB -gt 0) { [math]::Round((($sizeGB - $freeGB) / $sizeGB) * 100, 1) } else { 0 }

        [PSCustomObject]@{
            Drive       = $_.DeviceID
            TotalGB     = $sizeGB
            FreeGB      = $freeGB
            UsedPercent = $usedPercent
        }
    }

    # Cek Layanan Kritis Windows (Defender, Windows Update, Event Log, Firewall)
    $targetServices = @("WinDefend", "wuauserv", "EventLog", "MpsSvc")
    $services = foreach ($svcName in $targetServices) {
        $svc = Get-Service -Name $svcName -ErrorAction SilentlyContinue
        if ($svc) {
            [PSCustomObject]@{
                Name        = $svc.Name
                DisplayName = $svc.DisplayName
                Status      = $svc.Status.ToString()
            }
        }
    }

    [PSCustomObject]@{
        Timestamp    = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
        ComputerName = $env:COMPUTERNAME
        OSVersion    = $os.Caption
        UptimeDays   = [math]::Round($uptime.TotalDays, 2)
        CPUName      = $cpu.Name.Trim()
        CPULoadPct   = $cpu.LoadPercentage
        RAMTotalGB   = $totalRamGB
        RAMUsedGB    = $usedRamGB
        RAMUsedPct   = $ramPercent
        Disks        = $disks
        Services     = $services
    }
}
