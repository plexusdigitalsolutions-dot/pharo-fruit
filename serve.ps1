# Pharo Fruit - tiny static web server on http://localhost:3001
$port = 3001
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$mime = @{
  '.html'='text/html; charset=utf-8'; '.htm'='text/html; charset=utf-8'
  '.js'='text/javascript'; '.mjs'='text/javascript'; '.css'='text/css'
  '.json'='application/json'; '.glb'='model/gltf-binary'; '.gltf'='model/gltf+json'
  '.png'='image/png'; '.jpg'='image/jpeg'; '.jpeg'='image/jpeg'; '.webp'='image/webp'
  '.svg'='image/svg+xml'; '.ico'='image/x-icon'; '.mp4'='video/mp4'
  '.woff'='font/woff'; '.woff2'='font/woff2'
}
$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://localhost:$port/")
try { $listener.Start() } catch {
  Write-Host "Could not start on port $port. Is something else already using it?" -ForegroundColor Red
  Read-Host "Press Enter to close"; exit 1
}
Write-Host "Pharo Fruit is running at http://localhost:$port/  (close this window to stop)" -ForegroundColor Green
Start-Process "http://localhost:$port/"
while ($listener.IsListening) {
  $ctx = $listener.GetContext()
  $res = $ctx.Response
  try {
    $path = [Uri]::UnescapeDataString($ctx.Request.Url.AbsolutePath).TrimStart('/')
    if ($path -eq '') { $path = 'index.html' }
    $file = [IO.Path]::GetFullPath((Join-Path $root $path))
    if ($file.StartsWith($root) -and (Test-Path $file -PathType Leaf)) {
      $ext = [IO.Path]::GetExtension($file).ToLower()
      $res.ContentType = if ($mime.ContainsKey($ext)) { $mime[$ext] } else { 'application/octet-stream' }
      $bytes = [IO.File]::ReadAllBytes($file)
      $res.ContentLength64 = $bytes.Length
      $res.OutputStream.Write($bytes, 0, $bytes.Length)
      Write-Host "200 /$path"
    } else {
      $res.StatusCode = 404
      Write-Host "404 /$path" -ForegroundColor Yellow
    }
  } catch { $res.StatusCode = 500 } finally { $res.Close() }
}
