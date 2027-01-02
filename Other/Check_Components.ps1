# === Collect hardware identifiers ===
$uuid = (Get-CimInstance Win32_ComputerSystemProduct).UUID

$machineGuid = (Get-ItemProperty `
    -Path "HKLM:\SOFTWARE\Microsoft\Cryptography" `
    -Name "MachineGuid").MachineGuid

$raw = "$uuid|$machineGuid"

$sha256 = [System.Security.Cryptography.SHA256]::Create()
$bytes = [System.Text.Encoding]::UTF8.GetBytes($raw)
$hashBytes = $sha256.ComputeHash($bytes)

$fullHWID = [BitConverter]::ToString($hashBytes).Replace("-", "").ToLower()
$hwid = $fullHWID.Substring(0, 32)

# === Windows install / last reset date ===
$os = Get-CimInstance Win32_OperatingSystem
$lastReset = $os.InstallDate.ToString("dd/MM/yyyy HH:mm:ss")

# === Device name ===
$deviceName = $env:COMPUTERNAME

# === MAC address (first active physical network adapter) ===
$macAddress = (Get-NetAdapter | Where-Object { $_.Status -eq "Up" } |
    Select-Object -First 1 -ExpandProperty MacAddress)

if (-not $macAddress) {
    $macAddress = "Not available"
}

# === Private (local) IP ===
$privateIP = (Get-NetIPAddress -AddressFamily IPv4 |
    Where-Object { $_.IPAddress -notlike "127.*" -and $_.PrefixOrigin -ne "WellKnown" } |
    Select-Object -First 1 -ExpandProperty IPAddress)

if (-not $privateIP) {
    $privateIP = "Not available"
}

# === Public IP (requires internet connection) ===
try {
    $publicIP = (Invoke-RestMethod -Uri "https://api.ipify.org" -TimeoutSec 5)
} catch {
    $publicIP = "Not available (no connection or timeout)"
}

# === Final output ===
$output = @"

HWID: $hwid
Machine GUID: $machineGuid
Motherboard UUID: $uuid
Device Name: $deviceName
MAC Address: $macAddress
Private IP: $privateIP
Public IP: $publicIP
Last Windows Reset/Installation: $lastReset

"@

Clear-Host
Write-Host $output