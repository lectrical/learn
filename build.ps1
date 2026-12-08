# Builds the Windows and Android release apps.
#
#   .\build.ps1
#
# A Windows build needs an administrator terminal, so if this isn't one, the
# script opens one (Windows asks you to allow it) and carries on there.

$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)

if (-not $admin) {
    # The same PowerShell, running this script again. -NoExit keeps the window
    # open so you can read the result.
    $shell = (Get-Process -Id $PID).Path
    Start-Process $shell -Verb RunAs -ArgumentList '-NoExit', '-File', "`"$PSCommandPath`""
    return
}

Push-Location $PSScriptRoot

$builds = @(
    @{ Name = 'Windows'; Target = 'windows'; Output = 'build\windows\x64\runner\Release' }
    @{ Name = 'Android'; Target = 'apk'; Output = 'build\app\outputs\flutter-apk\app-release.apk' }
)

# One failing doesn't stop the other.
$results = foreach ($build in $builds) {
    Write-Host "`nBuilding $($build.Name)..." -ForegroundColor Cyan
    flutter build $build.Target --release | Out-Host
    @{ Name = $build.Name; Ok = ($LASTEXITCODE -eq 0); Output = Join-Path $PSScriptRoot $build.Output }
}

Write-Host ''
foreach ($result in $results) {
    if ($result.Ok) {
        Write-Host "$($result.Name) built: $($result.Output)" -ForegroundColor Green
    } else {
        Write-Host "$($result.Name) failed: see the messages above." -ForegroundColor Red
    }
}

Pop-Location
