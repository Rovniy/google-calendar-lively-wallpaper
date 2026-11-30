$root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)   # project folder
$app = Join-Path $root 'app'
$server = Join-Path $app 'server.ps1'

# first run: create the local config (it is in .gitignore, keeps your secret iCal link)
$cfgPath = Join-Path $root 'config.json'
if (-not (Test-Path $cfgPath)) {
    Copy-Item (Join-Path $root 'examples\config.example.json') $cfgPath
    Write-Host "Создан config.json. Вставь в него секретную iCal-ссылку (см. README.md)."
}
$cfg = Get-Content $cfgPath -Raw -Encoding UTF8 | ConvertFrom-Json
$port = if ($cfg.port) { $cfg.port } else { 8765 }
$psArgs = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$server`""

# autostart: shortcut in the Startup folder
$lnk = Join-Path ([Environment]::GetFolderPath('Startup')) 'Calendar Wallpaper.lnk'
$sh = New-Object -ComObject WScript.Shell
$s = $sh.CreateShortcut($lnk)
$s.TargetPath = "$env:WINDIR\System32\WindowsPowerShell\v1.0\powershell.exe"
$s.Arguments = $psArgs
$s.WorkingDirectory = $app
$s.WindowStyle = 7
$s.Save()

# start it now
Start-Process powershell.exe -ArgumentList $psArgs -WindowStyle Hidden
Start-Sleep -Seconds 2
Start-Process "http://localhost:$port/"

Write-Host ""
Write-Host "Готово. Сервер календаря запущен и будет стартовать вместе с Windows."
Write-Host "Адрес для Lively:  http://localhost:$port/"
Write-Host "Lively -> кнопка '+' -> вставь этот адрес -> применить."
