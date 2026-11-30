# Devuelve el enlace del menu a la pagina Peru en cifras
$ErrorActionPreference = "Stop"
$base = "D:\OpenCode_Gabriel"
$domain = ([IO.File]::ReadAllText((Join-Path $base "tools\domain.txt"))).Trim()
$usuario = "hugogabrielac"
if (Test-Path (Join-Path $base ".secrets\wordpress_usuario.txt")) {
  $u = ([IO.File]::ReadAllText((Join-Path $base ".secrets\wordpress_usuario.txt"))).Trim()
  if ($u) { $usuario = $u }
}
$pass = ([IO.File]::ReadAllText((Join-Path $base ".secrets\wordpress_app_password.txt"))).Trim()
$basico = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("$usuario`:$pass"))
$headers = @{ "Authorization" = "Basic $basico"; "Content-Type" = "application/json; charset=utf-8"; "User-Agent" = "Actualidad Economica (h----------.com)" }

$p = Invoke-RestMethod -Uri ("https://" + $domain + "/wp-json/wp/v2/pages/472?context=edit") -Headers $headers -TimeoutSec 60
$c = [string]$p.content.raw
if ($c.Contains('href="#datos-peru"')) {
  $c = $c.Replace('href="#datos-peru"', 'href="https://hugogabrielamarillo.com/peru-en-cifras/"')
  $json = @{ content = $c } | ConvertTo-Json -Depth 5 -Compress
  Invoke-RestMethod -Uri ("https://" + $domain + "/wp-json/wp/v2/pages/472") -Method Post -Headers $headers -Body ([Text.Encoding]::UTF8.GetBytes($json)) -TimeoutSec 90 | Out-Null
  Write-Host 'menu: Peru en cifras vuelve a apuntar a su pagina'
} else {
  Write-Host 'menu: sin cambios'
}
