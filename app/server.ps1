# Calendar Wallpaper - local server
# Serves the wallpaper page on http://localhost:<port>/ and proxies your
# Google Calendar iCal feeds (the page itself can't fetch them because of CORS).
# Works with stock Windows PowerShell 5.1, no admin rights needed.

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path      # app\ (served files)
$projectRoot = Split-Path -Parent $root                      # config.json lives here
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$utf8 = New-Object System.Text.UTF8Encoding($false)

function Read-Config {
    $path = Join-Path $projectRoot 'config.json'
    if (-not (Test-Path $path)) { $path = Join-Path $projectRoot 'examples\config.example.json' }
    $raw = [IO.File]::ReadAllText($path, $utf8)
    return $raw | ConvertFrom-Json
}

$cfg = Read-Config
$port = if ($cfg.port) { [int]$cfg.port } else { 8765 }
$cacheSeconds = if ($cfg.refreshMinutes) { [int]$cfg.refreshMinutes * 60 } else { 180 }

$cache = @{}   # url -> @{ at = DateTime; ics = string; err = string }

function Get-Ics([string]$url) {
    $now = Get-Date
    $hit = $cache[$url]
    if ($hit -and (($now - $hit.at).TotalSeconds -lt $cacheSeconds)) { return $hit }
    try {
        $wc = New-Object System.Net.WebClient
        $wc.Encoding = $utf8
        $wc.Headers.Add('User-Agent', 'CalendarWallpaper/1.0')
        $text = $wc.DownloadString($url)
        $entry = @{ at = $now; ics = $text; err = $null }
    } catch {
        # keep the last good copy if we have one
        $old = if ($hit) { $hit.ics } else { $null }
        $entry = @{ at = $now; ics = $old; err = $_.Exception.Message }
    }
    $cache[$url] = $entry
    return $entry
}

function Build-Data {
    $c = Read-Config   # re-read so edits to config.json apply without restart
    $list = @()
    foreach ($cal in @($c.calendars)) {
        if (-not $cal.url -or $cal.url -like '*PASTE*') { continue }
        $r = Get-Ics $cal.url
        $list += [ordered]@{
            name  = $cal.name
            color = $cal.color
            email = $cal.email
            ics   = $r.ics
            error = $r.err
        }
    }
    $obj = [ordered]@{
        generatedAt = (Get-Date).ToString('o')
        settings    = $c.display
        calendars   = $list
    }
    return ($obj | ConvertTo-Json -Depth 6 -Compress)
}

$mime = @{
    '.html' = 'text/html; charset=utf-8'
    '.js'   = 'text/javascript; charset=utf-8'
    '.css'  = 'text/css; charset=utf-8'
    '.json' = 'application/json; charset=utf-8'
    '.png'  = 'image/png'
    '.jpg'  = 'image/jpeg'
    '.jpeg' = 'image/jpeg'
    '.webp' = 'image/webp'
}

function Send($stream, [int]$code, [string]$type, [byte[]]$body) {
    $status = @{ 200 = 'OK'; 404 = 'Not Found'; 500 = 'Internal Server Error' }[$code]
    $head = "HTTP/1.1 $code $status`r`nContent-Type: $type`r`nContent-Length: $($body.Length)`r`nCache-Control: no-store`r`nConnection: close`r`n`r`n"
    $hb = [Text.Encoding]::ASCII.GetBytes($head)
    $stream.Write($hb, 0, $hb.Length)
    $stream.Write($body, 0, $body.Length)
    $stream.Flush()
}

try {
    $listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, $port)
    $listener.Start()
} catch {
    # port busy = server already running; nothing to do
    exit 0
}

while ($true) {
    $client = $listener.AcceptTcpClient()
    try {
        $client.ReceiveTimeout = 5000
        $stream = $client.GetStream()
        $reader = New-Object System.IO.StreamReader($stream, [Text.Encoding]::ASCII, $false, 4096, $true)
        $line = $reader.ReadLine()
        while ($true) { $h = $reader.ReadLine(); if ($h -eq $null -or $h -eq '') { break } }
        if (-not $line) { continue }
        $path = ($line -split ' ')[1]
        if ($path -match '\?') { $path = $path.Substring(0, $path.IndexOf('?')) }

        if ($path -eq '/data') {
            Send $stream 200 'application/json; charset=utf-8' ($utf8.GetBytes((Build-Data)))
        } else {
            if ($path -eq '/' -or $path -eq '') { $path = '/index.html' }
            $rel = [Uri]::UnescapeDataString($path.TrimStart('/')) -replace '/', '\'
            $file = [IO.Path]::GetFullPath((Join-Path $root $rel))
            $ext = [IO.Path]::GetExtension($file).ToLower()
            $name = [IO.Path]::GetFileName($file).ToLower()
            if ($file.StartsWith($root) -and $name -notlike 'config*.json' -and (Test-Path $file -PathType Leaf) -and $mime.ContainsKey($ext)) {
                Send $stream 200 $mime[$ext] ([IO.File]::ReadAllBytes($file))
            } else {
                Send $stream 404 'text/plain; charset=utf-8' ($utf8.GetBytes('not found'))
            }
        }
    } catch {
        try { Send $stream 500 'text/plain; charset=utf-8' ($utf8.GetBytes($_.Exception.Message)) } catch {}
    } finally {
        $client.Close()
    }
}
