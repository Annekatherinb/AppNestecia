$projectRoot = Split-Path -Parent $PSScriptRoot
Set-Location $projectRoot

$env:JAVA_HOME = "C:\Users\Anne\.jdks\jdk17.0.21_1"
$emulatorId = "Medium_Phone_API_37.0"

Write-Host "Verificando emulador Android ($emulatorId)..." -ForegroundColor Cyan
$devices = flutter devices
if ($devices -notmatch "emulator") {
    Write-Host "Lanzando emulador $emulatorId..." -ForegroundColor Yellow
    flutter emulators --launch $emulatorId
    Write-Host "Esperando arranque del emulador..." -ForegroundColor Yellow
    Start-Sleep -Seconds 12
}

Write-Host "Compilando y ejecutando AppNestecia en emulador Android..." -ForegroundColor Green
flutter run -d $emulatorId --dart-define-from-file=config/dev.json
