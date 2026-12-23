# Publica el comparativo: seis cuadros en la portada y los 19 en /peru-en-cifras/
$ErrorActionPreference = "Stop"
$base = Split-Path -Parent $PSScriptRoot
$domain = ([IO.File]::ReadAllText((Join-Path $base "tools\domain.txt"))).Trim()
$usuario = "hugogabrielac"
if (Test-Path (Join-Path $base ".secrets\wordpress_usuario.txt")) {
  $u = ([IO.File]::ReadAllText((Join-Path $base ".secrets\wordpress_usuario.txt"))).Trim()
  if ($u) { $usuario = $u }
}
$pass = $env:WP_APP_PASSWORD
if (-not $pass) { $pass = ([IO.File]::ReadAllText((Join-Path $base ".secrets\wordpress_app_password.txt"))).Trim() }
$basico = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("$usuario`:$pass"))
$headers = @{ "Authorization" = "Basic $basico"; "Content-Type" = "application/json; charset=utf-8"; "User-Agent" = "Actualidad Economica (h----------.com)" }

$rutaPortada = Join-Path $base "web\portada\datos\comparativo.html"
$rutaCompleto = Join-Path $base "web\portada\datos\comparativo_completo.html"
if (-not (Test-Path $rutaPortada)) { Write-Host 'aviso: falta comparativo.html'; exit 1 }

# 1) portada: seis cuadros entre marcadores
$frag = [IO.File]::ReadAllText($rutaPortada, [Text.Encoding]::UTF8)
$p = Invoke-RestMethod -Uri ("https://" + $domain + "/wp-json/wp/v2/pages/472?context=edit") -Headers $headers -TimeoutSec 60
$c = [string]$p.content.raw
$i = $c.IndexOf('<!-- ae-datos:inicio -->')
$j = $c.IndexOf('<!-- ae-datos:fin -->')
if ($i -lt 0 -or $j -lt $i) { Write-Host 'aviso: la portada no tiene marcadores ae-datos'; exit 1 }
$c = $c.Substring(0, $i + '<!-- ae-datos:inicio -->'.Length) + '<!-- wp:html -->' + $frag + '<!-- /wp:html -->' + $c.Substring($j)
$json = @{ content = $c } | ConvertTo-Json -Depth 5 -Compress
Invoke-RestMethod -Uri ("https://" + $domain + "/wp-json/wp/v2/pages/472") -Method Post -Headers $headers -Body ([Text.Encoding]::UTF8.GetBytes($json)) -TimeoutSec 120 | Out-Null
Write-Host ('portada: seis cuadros publicados (' + $frag.Length + ' bytes)')

# 2) pagina Peru en cifras: los 19 cuadros
if (Test-Path $rutaCompleto) {
  $fragC = [IO.File]::ReadAllText($rutaCompleto, [Text.Encoding]::UTF8)
  $contenido = '<!-- wp:html -->' + $fragC + '<!-- /wp:html -->'
  $json2 = @{ content = $contenido; status = 'publish' } | ConvertTo-Json -Depth 5 -Compress
  Invoke-RestMethod -Uri ("https://" + $domain + "/wp-json/wp/v2/pages/1146") -Method Post -Headers $headers -Body ([Text.Encoding]::UTF8.GetBytes($json2)) -TimeoutSec 120 | Out-Null
  Write-Host ('peru-en-cifras: 19 cuadros publicados (' + $fragC.Length + ' bytes)')
} else {
  Write-Host 'aviso: falta comparativo_completo.html'
}
