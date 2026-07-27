$host.UI.RawUI.WindowTitle = "ASUS TUF F17 Trackpad Fix"
Write-Host "=== ASUS TUF Gaming F17 Trackpad Repair ===" -ForegroundColor Cyan
Write-Host ""

$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object Security.Principal.WindowsPrincipal $identity
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "This script must run as Administrator." -ForegroundColor Red
    Write-Host "Start fix-trackpad.bat and accept the Windows UAC prompt." -ForegroundColor Yellow
    exit 1
}

function Get-ElanAcpiDevice {
    @(Get-PnpDevice -ErrorAction SilentlyContinue | Where-Object { $_.InstanceId -like "ACPI\ELAN1203\*" })
}

function Set-DwordIfPathExists($Path, $Name, $Value) {
    if (Test-Path -LiteralPath $Path) {
        Set-ItemProperty -LiteralPath $Path -Name $Name -Value $Value -Type DWord -ErrorAction SilentlyContinue
    }
}

$existing = Get-PnpDevice -FriendlyName "ASUS Precision Touchpad" -ErrorAction SilentlyContinue
if ($existing -and $existing.Status -eq "OK") {
    Write-Host "ASUS Precision Touchpad is already installed and working." -ForegroundColor Green
    exit 0
}

Write-Host "[1/4] Enabling ASUS touchpad toggles..." -ForegroundColor Yellow
$asusPaths = @(
    "HKLM:\SOFTWARE\ASUS\ASUS System Control Interface\AsusOptimization\ASUS Keyboard Hotkeys",
    "HKLM:\SOFTWARE\ASUS\Armoury Crate Service\SystemFeature"
)
foreach ($path in $asusPaths) {
    Set-DwordIfPathExists $path "DeviceTouchpad" 1
    Set-DwordIfPathExists $path "TouchPadStatus" 1
}
Write-Host "   Done" -ForegroundColor Green

Write-Host "[2/4] Applying ELAN1203 power-management fixes..." -ForegroundColor Yellow
$elanDevices = Get-ElanAcpiDevice
if ($elanDevices.Count -eq 0) {
    Write-Host "   No ACPI\\ELAN1203 device found yet; continuing with driver installation." -ForegroundColor DarkYellow
} else {
    foreach ($device in $elanDevices) {
        $deviceParams = "HKLM:\SYSTEM\CurrentControlSet\Enum\$($device.InstanceId)\Device Parameters"
        Set-DwordIfPathExists $deviceParams "EnhancedPowerManagementEnabled" 0

        if (Test-Path -LiteralPath $deviceParams) {
            Get-ChildItem -LiteralPath $deviceParams -ErrorAction SilentlyContinue | ForEach-Object {
                Set-DwordIfPathExists $_.PSPath "D3ColdSupported" 0
            }
        }
    }
    Write-Host "   Updated $($elanDevices.Count) ELAN1203 device instance(s)." -ForegroundColor Green
}

Write-Host "[3/4] Verifying and installing bundled ASUS Precision Touchpad driver..." -ForegroundColor Yellow
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$driverDir = Join-Path $scriptDir "driver"
$driverFiles = @{
    "AsusPTPFilter.cat" = "3D21AD49CAEED760E578877BB43CBF539B7530F1DACC85FA89D133CF6A2F8814"
    "AsusPTPFilter.inf" = "BF18060A3EF4BA6F33A1511B7C09F2F994D3475A70CCE0E5799E39B57A3F3098"
    "AsusPTPFilter.sys" = "6DDB45BB99F57514ED138D04403C4E1D39FBFECB9F533149DB5F42547590D2A7"
}

foreach ($name in $driverFiles.Keys) {
    $file = Join-Path $driverDir $name
    if (-not (Test-Path -LiteralPath $file)) {
        Write-Host "   Missing driver file: $file" -ForegroundColor Red
        exit 1
    }

    $hash = (Get-FileHash -Algorithm SHA256 -LiteralPath $file).Hash
    if ($hash -ne $driverFiles[$name]) {
        Write-Host "   Hash mismatch for $name" -ForegroundColor Red
        Write-Host "   Expected: $($driverFiles[$name])" -ForegroundColor Red
        Write-Host "   Actual:   $hash" -ForegroundColor Red
        exit 1
    }
}

$catFile = Join-Path $driverDir "AsusPTPFilter.cat"
$signature = Get-AuthenticodeSignature -LiteralPath $catFile
if ($signature.Status -ne "Valid") {
    Write-Host "   Driver catalog signature is not valid: $($signature.Status)" -ForegroundColor Red
    exit 1
}

$infFile = Join-Path $driverDir "AsusPTPFilter.inf"
Write-Host "   Driver files verified. Installing with pnputil..." -ForegroundColor Green
$addResult = pnputil /add-driver "$infFile" /install 2>&1
Write-Host "   $addResult" -ForegroundColor Gray

Write-Host "   Scanning for hardware changes..." -ForegroundColor Yellow
$null = pnputil /scan-devices 2>&1
Start-Sleep -Seconds 3

Write-Host "[4/4] Restarting the relevant I2C controller(s)..." -ForegroundColor Yellow
$elanDevices = Get-ElanAcpiDevice
$parentIds = @()
foreach ($device in $elanDevices) {
    $parent = Get-PnpDeviceProperty -InstanceId $device.InstanceId -KeyName "DEVPKEY_Device_Parent" -ErrorAction SilentlyContinue
    if ($parent.Data) { $parentIds += $parent.Data }
}

$controllers = @()
foreach ($parentId in ($parentIds | Sort-Object -Unique)) {
    $controller = Get-PnpDevice -InstanceId $parentId -ErrorAction SilentlyContinue
    if ($controller) { $controllers += $controller }
}

if ($controllers.Count -eq 0) {
    $controllers = @(Get-PnpDevice -ErrorAction SilentlyContinue | Where-Object { $_.FriendlyName -like "*Serial IO I2C Host Controller*" })
}

foreach ($controller in $controllers) {
    Write-Host "   Restarting: $($controller.FriendlyName)" -ForegroundColor Cyan
    Disable-PnpDevice -InstanceId $controller.InstanceId -Confirm:$false -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2
    Enable-PnpDevice -InstanceId $controller.InstanceId -Confirm:$false -ErrorAction SilentlyContinue
}
Start-Sleep -Seconds 5
Write-Host "   Done" -ForegroundColor Green

$check = Get-PnpDevice -FriendlyName "ASUS Precision Touchpad" -ErrorAction SilentlyContinue
if ($check -and $check.Status -eq "OK") {
    $version = (Get-PnpDeviceProperty -InstanceId $check.InstanceId -KeyName "DEVPKEY_Device_DriverVersion" -ErrorAction SilentlyContinue).Data
    Write-Host ""
    Write-Host "=== TRACKPAD SUCCESSFULLY REPAIRED ===" -ForegroundColor Green
    Write-Host "Driver version: $version" -ForegroundColor Cyan
    Write-Host "Settings: Bluetooth & devices > Touchpad" -ForegroundColor Cyan
} else {
    Write-Host ""
    Write-Host "Trackpad could not be repaired automatically." -ForegroundColor Red
    Write-Host "Restart Windows and run this script again. If it still fails, install driver\\AsusPTPFilter.inf manually from Device Manager." -ForegroundColor Yellow
}

pause
