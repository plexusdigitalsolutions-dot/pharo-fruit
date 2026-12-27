# Pharo Fruit - tiny static web server on http://localhost:3001
# Supports byte-range requests (needed for video seeking and looping) and disables caching.
$port = 3001
# Turn off the console's "QuickEdit" mode: clicking in this window would otherwise pause it and freeze the server
try {
  Add-Type -Namespace PF -Name Con -MemberDefinition '[DllImport("kernel32.dll")] public static extern System.IntPtr GetStdHandle(int h); [DllImport("kernel32.dll")] public static extern bool GetConsoleMode(System.IntPtr h, out uint m); [DllImport("kernel32.dll")] public static extern bool SetConsoleMode(System.IntPtr h, uint m);'
  $h = [PF.Con]::GetStdHandle(-10); $m = 0
  if ([PF.Con]::GetConsoleMode($h, [ref]$m)) { [void][PF.Con]::SetConsoleMode($h, (($m -band (-bnot 0x0040)) -bor 0x0080)) }
} catch {}
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$mime = @{
  '.html'='text/html; charset=utf-8'; '.htm'='text/html; charset=utf-8'
  '.js'='text/javascript'; '.mjs'='text/javascript'; '.css'='text/css'
  '.json'='application/json'; '.txt'='text/plain; charset=utf-8'
  '.glb'='model/gltf-binary'; '.gltf'='model/gltf+json'
  '.png'='image/png'; '.jpg'='image/jpeg'; '.jpeg'='image/jpeg'; '.webp'='image/webp'
  '.svg'='image/svg+xml'; '.ico'='image/x-icon'; '.mp4'='video/mp4'; '.webm'='video/webm'
  '.woff'='font/woff'; '.woff2'='font/woff2'
}
$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://localhost:$port/")
try { $listener.Start() } catch {
  Write-Host "Could not start on port $port. Is something else already using it?" -ForegroundColor Red
  Read-Host "Press Enter to close"; exit 1
}
Write-Host "Pharo Fruit is running at http://localhost:$port/  (close this window to stop)" -ForegroundColor Green
Write-Host "Tip: if the page ever stops loading, click this window and press Esc."
Start-Process "http://localhost:$port/"
while ($listener.IsListening) {
  $ctx = $listener.GetContext()
  $req = $ctx.Request
  $res = $ctx.Response
  try {
    $path = [Uri]::UnescapeDataString($req.Url.AbsolutePath).TrimStart('/')
    if ($path -eq '') { $path = 'index.html' }
    $file = [IO.Path]::GetFullPath((Join-Path $root $path))
    if ($file.StartsWith($root) -and (Test-Path $file -PathType Leaf)) {
      $ext = [IO.Path]::GetExtension($file).ToLower()
      $res.ContentType = if ($mime.ContainsKey($ext)) { $mime[$ext] } else { 'application/octet-stream' }
      $res.Headers.Add('Accept-Ranges', 'bytes')
      $res.Headers.Add('Cache-Control', 'no-store')
      $fs = [IO.File]::OpenRead($file)
      try {
        $len = $fs.Length
        $start = 0; $end = $len - 1
        $range = $req.Headers['Range']
        if ($range -and $range -match '^bytes=(\d*)-(\d*)$') {
          if ($matches[1] -ne '') { $start = [int64]$matches[1] }
          if ($matches[2] -ne '') { $end = [Math]::Min([int64]$matches[2], $len - 1) }
          if ($matches[1] -eq '' -and $matches[2] -ne '') { $start = [Math]::Max(0, $len - [int64]$matches[2]); $end = $len - 1 }
          if ($start -gt $end -or $start -ge $len) {
            $res.StatusCode = 416
            $res.Headers.Add('Content-Range', "bytes */$len")
            $res.ContentLength64 = 0
            continue
          }
          $res.StatusCode = 206
          $res.Headers.Add('Content-Range', "bytes $start-$end/$len")
        }
        $count = $end - $start + 1
        $res.ContentLength64 = $count
        if ($req.HttpMethod -ne 'HEAD') {
          $fs.Seek($start, 'Begin') | Out-Null
          $buf = New-Object byte[] 65536
          $left = $count
          while ($left -gt 0) {
            $n = $fs.Read($buf, 0, [int][Math]::Min($buf.Length, $left))
            if ($n -le 0) { break }
            try { $res.OutputStream.Write($buf, 0, $n) } catch { break }
            $left -= $n
          }
        }
      } finally { $fs.Close() }
    } else {
      $res.StatusCode = 404
      Write-Host "404 /$path" -ForegroundColor Yellow
    }
  } catch { try { $res.StatusCode = 500 } catch {} } finally { try { $res.Close() } catch {} }
}
