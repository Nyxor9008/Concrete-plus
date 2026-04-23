param(
    [Parameter(Mandatory=$false)]
    [string]$ScreenName = "latest_screenshot"
)

$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"

Write-Host "Preparing device..."
& $adb shell settings put global policy_control immersive.full=*

Start-Sleep -Seconds 2

if (-not (Test-Path "screenshot")) { New-Item -ItemType Directory "screenshot" }

$filename = "screenshot\$ScreenName.png"
Write-Host "Capturing screen..."
& $adb shell screencap -p /sdcard/screen.png
& $adb pull /sdcard/screen.png $filename
& $adb shell rm /sdcard/screen.png

Write-Host "Restoring UI..."
& $adb shell settings put global policy_control null

Write-Host "Done! Saved to $filename"
