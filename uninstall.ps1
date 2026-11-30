$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$lnk = Join-Path ([Environment]::GetFolderPath('Startup')) 'Calendar Wallpaper.lnk'
if (Test-Path $lnk) { Remove-Item $lnk }
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" |
  Where-Object { $_.CommandLine -like "*$root*server.ps1*" } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
Write-Host "Автозапуск убран, сервер остановлен. Папку можно удалить."
