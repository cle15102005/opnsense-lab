# Provision VirtualBox VMs for the OPNsense HA lab.
# Full mode (default, >=16 GB host): 2 OPNsense + 4 Alpine + 1 Ubuntu Mon-Stack.
# Lite mode (-Lite, 8 GB host): reduced RAM (1024 MB / 128 MB), skips Mon-Stack VM,
# and attaches NIC4 to VirtualBox Host-Only Adapter for direct host Docker/WebGUI access.
# Usage:
#   .\create_vms.ps1 -VmRoot "D:\VMs\opnsense-lab" -OpnsenseIso "D:\ISOs\OPNsense-26.1.iso" -AlpineIso "D:\ISOs\alpine-virt.iso"
#   .\create_vms.ps1 -Lite -VmRoot "D:\VMs\opnsense-lab" -OpnsenseIso "D:\ISOs\OPNsense-26.1.iso" -AlpineIso "D:\ISOs\alpine-virt.iso"

param(
    [Parameter(Mandatory = $true)] [string]$VmRoot,
    [string]$OpnsenseIso = "",
    [string]$AlpineIso = "",
    [string]$MonStackIso = "",
    [switch]$Lite,
    [string]$HostOnlyAdapter = "VirtualBox Host-Only Ethernet Adapter",
    [string]$VBoxManage = "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe"
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path $VBoxManage)) {
    throw "VBoxManage not found at $VBoxManage"
}

New-Item -ItemType Directory -Force -Path $VmRoot | Out-Null

function New-LabVm {
    param(
        [string]$Name,
        [string]$OsType,
        [int]$RamMb,
        [int]$Cpus,
        [int]$DiskMb,
        [string[]]$IntNets,
        [string]$IsoPath,
        [string]$HostOnly = ""
    )

    & $VBoxManage createvm --name $Name --ostype $OsType --basefolder $VmRoot --register
    & $VBoxManage modifyvm $Name --memory $RamMb --cpus $Cpus --vram 16 --acpi on --ioapic on --boot1 dvd --boot2 disk

    for ($i = 0; $i -lt $IntNets.Count; $i++) {
        $nic = $i + 1
        # Intel PRO/1000 MT Server (82545EM) provides stable FreeBSD em(4) driver and 802.1Q VLAN support.
        & $VBoxManage modifyvm $Name "--nic$nic" intnet "--intnet$nic" $IntNets[$i] "--nictype$nic" 82545EM "--nicpromisc$nic" allow-all
    }

    if ($HostOnly) {
        $nic = $IntNets.Count + 1
        & $VBoxManage modifyvm $Name "--nic$nic" hostonly "--hostonlyadapter$nic" $HostOnly "--nictype$nic" 82545EM
    }

    $diskPath = Join-Path (Join-Path $VmRoot $Name) "$Name.vdi"
    & $VBoxManage createmedium disk --filename $diskPath --size $DiskMb --format VDI
    & $VBoxManage storagectl $Name --name "SATA" --add sata --controller IntelAhci
    & $VBoxManage storageattach $Name --storagectl "SATA" --port 0 --device 0 --type hdd --medium $diskPath

    if ($IsoPath -and (Test-Path $IsoPath)) {
        & $VBoxManage storageattach $Name --storagectl "SATA" --port 1 --device 0 --type dvddrive --medium $IsoPath
    }
}

$masterRam = if ($Lite) { 1024 } else { 2048 }
$backupRam = if ($Lite) { 1024 } else { 1536 }
$clientRam = if ($Lite) { 128 }  else { 256 }
$hostNic   = if ($Lite) { $HostOnlyAdapter } else { "" }

# OPNsense HA pair: em0=net-wan, em1=net-lan-trunk (802.1Q), em2=net-sync (, em3=hostonly in Lite mode)
New-LabVm -Name "OPNsense-Master" -OsType "FreeBSD_64" -RamMb $masterRam -Cpus 2 -DiskMb 16384 -IntNets @("net-wan", "net-lan-trunk", "net-sync") -IsoPath $OpnsenseIso -HostOnly $hostNic
New-LabVm -Name "OPNsense-Backup" -OsType "FreeBSD_64" -RamMb $backupRam -Cpus 2 -DiskMb 16384 -IntNets @("net-wan", "net-lan-trunk", "net-sync") -IsoPath $OpnsenseIso -HostOnly $hostNic

# Lightweight Alpine Linux clients
New-LabVm -Name "DMZ-Web"      -OsType "Linux_64" -RamMb $clientRam -Cpus 1 -DiskMb 2048 -IntNets @("net-lan-trunk") -IsoPath $AlpineIso
New-LabVm -Name "Admin-PC"     -OsType "Linux_64" -RamMb $clientRam -Cpus 1 -DiskMb 2048 -IntNets @("net-lan-trunk") -IsoPath $AlpineIso
New-LabVm -Name "WiFi-Guest"   -OsType "Linux_64" -RamMb $clientRam -Cpus 1 -DiskMb 2048 -IntNets @("net-lan-trunk") -IsoPath $AlpineIso
New-LabVm -Name "WAN-Attacker" -OsType "Linux_64" -RamMb $clientRam -Cpus 1 -DiskMb 2048 -IntNets @("net-wan")       -IsoPath $AlpineIso

if (-not $Lite) {
    # Monitoring & SSO host on VLAN 20 (Ubuntu/Debian)
    New-LabVm -Name "Mon-Stack" -OsType "Ubuntu_64" -RamMb 2560 -Cpus 2 -DiskMb 20480 -IntNets @("net-lan-trunk") -IsoPath $MonStackIso
    Write-Output "Provisioned 7 lab VMs (Full mode) under $VmRoot"
} else {
    Write-Output "Provisioned 6 lab VMs (Lite mode for 8 GB host) under $VmRoot"
}
