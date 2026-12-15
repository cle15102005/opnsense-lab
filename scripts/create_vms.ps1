# Provision all 7 VirtualBox VMs for the OPNsense HA lab on the host machine.
# Usage: .\create_vms.ps1 -VmRoot "D:\VMs\opnsense-lab" -OpnsenseIso "D:\ISOs\OPNsense-26.1.iso" -AlpineIso "D:\ISOs\alpine-virt-3.25.0-x86_64.iso"

param(
    [Parameter(Mandatory = $true)] [string]$VmRoot,
    [string]$OpnsenseIso = "",
    [string]$AlpineIso = "",
    [string]$MonStackIso = "",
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
        [string]$IsoPath
    )

    & $VBoxManage createvm --name $Name --ostype $OsType --basefolder $VmRoot --register
    & $VBoxManage modifyvm $Name --memory $RamMb --cpus $Cpus --vram 16 --acpi on --ioapic on --boot1 dvd --boot2 disk

    for ($i = 0; $i -lt $IntNets.Count; $i++) {
        $nic = $i + 1
        # Intel PRO/1000 MT Server (82545EM) provides stable FreeBSD em(4) driver and 802.1Q VLAN support.
        & $VBoxManage modifyvm $Name "--nic$nic" intnet "--intnet$nic" $IntNets[$i] "--nictype$nic" 82545EM "--nicpromisc$nic" allow-all
    }

    $diskPath = Join-Path (Join-Path $VmRoot $Name) "$Name.vdi"
    & $VBoxManage createmedium disk --filename $diskPath --size $DiskMb --format VDI
    & $VBoxManage storagectl $Name --name "SATA" --add sata --controller IntelAhci
    & $VBoxManage storageattach $Name --storagectl "SATA" --port 0 --device 0 --type hdd --medium $diskPath

    if ($IsoPath -and (Test-Path $IsoPath)) {
        & $VBoxManage storageattach $Name --storagectl "SATA" --port 1 --device 0 --type dvddrive --medium $IsoPath
    }
}

# OPNsense HA pair: em0=net-wan, em1=net-lan-trunk (802.1Q), em2=net-sync
New-LabVm -Name "OPNsense-Master" -OsType "FreeBSD_64" -RamMb 2048 -Cpus 2 -DiskMb 16384 -IntNets @("net-wan", "net-lan-trunk", "net-sync") -IsoPath $OpnsenseIso
New-LabVm -Name "OPNsense-Backup" -OsType "FreeBSD_64" -RamMb 1536 -Cpus 2 -DiskMb 16384 -IntNets @("net-wan", "net-lan-trunk", "net-sync") -IsoPath $OpnsenseIso

# Lightweight Alpine Linux clients (256 MB RAM each)
New-LabVm -Name "DMZ-Web"      -OsType "Linux_64" -RamMb 256 -Cpus 1 -DiskMb 2048 -IntNets @("net-lan-trunk") -IsoPath $AlpineIso
New-LabVm -Name "Admin-PC"     -OsType "Linux_64" -RamMb 256 -Cpus 1 -DiskMb 2048 -IntNets @("net-lan-trunk") -IsoPath $AlpineIso
New-LabVm -Name "WiFi-Guest"   -OsType "Linux_64" -RamMb 256 -Cpus 1 -DiskMb 2048 -IntNets @("net-lan-trunk") -IsoPath $AlpineIso
New-LabVm -Name "WAN-Attacker" -OsType "Linux_64" -RamMb 256 -Cpus 1 -DiskMb 2048 -IntNets @("net-wan")       -IsoPath $AlpineIso

# Monitoring & SSO host on VLAN 20 (Ubuntu/Debian)
New-LabVm -Name "Mon-Stack"    -OsType "Ubuntu_64" -RamMb 2560 -Cpus 2 -DiskMb 20480 -IntNets @("net-lan-trunk") -IsoPath $MonStackIso

Write-Output "Provisioned 7 lab VMs under $VmRoot"
