$host.UI.RawUI.WindowTitle = "ASUS TUF F17 Trackpad Fix"
Write-Host "=== ASUS TUF Gaming F17 Trackpad Repair ===" -ForegroundColor Cyan
Write-Host ""

# Require admin
$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object Security.Principal.WindowsPrincipal $identity
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "This script must run as Administrator!" -ForegroundColor Red
    Write-Host "Right-click the .bat file and select 'Run as administrator'." -ForegroundColor Yellow
    exit 1
}

# Check if driver already installed
$existing = Get-PnpDevice -FriendlyName "ASUS Precision Touchpad" -ErrorAction SilentlyContinue
if ($existing -and $existing.Status -eq "OK") {
    Write-Host "ASUS Precision Touchpad is already installed and working." -ForegroundColor Green
    exit 0
}

Write-Host "[1/4] Enable touchpad in ASUS registry (in case disabled by Fn+F9)..." -ForegroundColor Yellow
$asusPaths = @(
    "HKLM:\SOFTWARE\ASUS\ASUS System Control Interface\AsusOptimization\ASUS Keyboard Hotkeys",
    "HKLM:\SOFTWARE\ASUS\Armoury Crate Service\SystemFeature"
)
foreach ($p in $asusPaths) {
    if (Test-Path $p) {
        Set-ItemProperty -Path $p -Name "DeviceTouchpad" -Value 1 -Type DWord -ErrorAction SilentlyContinue
        Set-ItemProperty -Path $p -Name "TouchPadStatus" -Value 1 -Type DWord -ErrorAction SilentlyContinue
    }
}
Write-Host "   Done" -ForegroundColor Green

Write-Host "[2/4] Disable aggressive power management for ELAN touchpad..." -ForegroundColor Yellow
$deviceParams = "HKLM:\SYSTEM\CurrentControlSet\Enum\ACPI\ELAN1203\4&37ed566&0\Device Parameters"
if (Test-Path $deviceParams) {
    Set-ItemProperty -Path $deviceParams -Name "EnhancedPowerManagementEnabled" -Value 0 -Type DWord -ErrorAction SilentlyContinue
}
$d3coldPath = "HKLM:\SYSTEM\CurrentControlSet\Enum\ACPI\ELAN1203\4&37ed566&0\Device Parameters\e5b3b5ac-9725-4f78-963f-03dfb1d828c7"
if (Test-Path $d3coldPath) {
    Set-ItemProperty -Path $d3coldPath -Name "D3ColdSupported" -Value 0 -Type DWord -ErrorAction SilentlyContinue
}
Write-Host "   Done" -ForegroundColor Green

Write-Host "[3/4] Install ASUS Precision Touchpad driver from local files..." -ForegroundColor Yellow
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$driverDir = Join-Path $scriptDir "driver"
$infFile = Join-Path $driverDir "AsusPTPFilter.inf"

if (Test-Path $infFile) {
    Write-Host "   Found driver files in: $driverDir" -ForegroundColor Cyan

    # Add driver to driver store
    Write-Host "   Adding driver to Driver Store..." -ForegroundColor Yellow
    $addResult = pnputil /add-driver "$infFile" /install 2>&1
    Write-Host "   $addResult" -ForegroundColor Gray

    # Force rescan of devices
    Write-Host "   Scanning for hardware changes..." -ForegroundColor Yellow
    $null = pnputil /scan-devices 2>&1
    Start-Sleep -Seconds 3
} else {
    Write-Host "   ERROR: Driver files not found at $driverDir" -ForegroundColor Red
    Write-Host "   Make sure the 'driver' folder is next to this script." -ForegroundColor Yellow
    exit 1
}

Write-Host "[4/4] Restarting I2C controller and touchpad device..." -ForegroundColor Yellow
$i2cController = Get-PnpDevice | Where-Object { $_.InstanceId -like "*43E8*" -and $_.Class -eq "System" }
if ($i2cController) {
    Disable-PnpDevice -InstanceId $i2cController.InstanceId -Confirm:$false -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 3
    Enable-PnpDevice -InstanceId $i2cController.InstanceId -Confirm:$false -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 5
}
Write-Host "   Done" -ForegroundColor Green

# Check result
$check = Get-PnpDevice -FriendlyName "ASUS Precision Touchpad" -ErrorAction SilentlyContinue
if ($check -and $check.Status -eq "OK") {
    Write-Host ""
    Write-Host "=== TRACKPAD SUCCESSFULLY REPAIRED! ===" -ForegroundColor Green
    Write-Host "Driver version: $((Get-PnpDeviceProperty -InstanceId $check.InstanceId -KeyName 'DEVPKEY_Device_DriverVersion' -ErrorAction SilentlyContinue).Data)" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "You can now configure gestures in:" -ForegroundColor White
    Write-Host "  Settings > Bluetooth & devices > Touchpad" -ForegroundColor Cyan
} else {
    Write-Host ""
    Write-Host "Trackpad could not be repaired automatically." -ForegroundColor Red
    Write-Host "Try rebooting your computer and running this script again." -ForegroundColor Yellow
    Write-Host ""
    Write-Host "If the issue persists, manually install the driver:" -ForegroundColor Yellow
    Write-Host "  1. Open Device Manager" -ForegroundColor White
    Write-Host "  2. Right-click 'I2C HID Device' > Update driver" -ForegroundColor White
    Write-Host "  3. Browse my computer > Let me pick" -ForegroundColor White
    Write-Host "  4. Have Disk > Browse to the 'driver' folder in this repo" -ForegroundColor White
    Write-Host "  5. Select AsusPTPFilter.inf and install" -ForegroundColor White
}
pause
