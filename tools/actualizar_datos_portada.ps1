# Inserta el comparativo internacional en la portada (entre marcadores)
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

$rutaFrag = Join-Path $base "web\portada\datos\comparativo.html"
if (-not (Test-Path $rutaFrag)) { Write-Host 'aviso: falta comparativo.html'; exit 1 }
$frag = [IO.File]::ReadAllText($rutaFrag, [Text.Encoding]::UTF8)

$p = Invoke-RestMethod -Uri ("https://" + $domain + "/wp-json/wp/v2/pages/472?context=edit") -Headers $headers -TimeoutSec 60
$c = [string]$p.content.raw
$i = $c.IndexOf('<!-- ae-datos:inicio -->')
$j = $c.IndexOf('<!-- ae-datos:fin -->')
if ($i -lt 0 -or $j -lt $i) { Write-Host 'aviso: la portada no tiene marcadores ae-datos'; exit 1 }
$c = $c.Substring(0, $i + '<!-- ae-datos:inicio -->'.Length) + '<!-- wp:html -->' + $frag + '<!-- /wp:html -->' + $c.Substring($j)

$json = @{ content = $c } | ConvertTo-Json -Depth 5 -Compress
Invoke-RestMethod -Uri ("https://" + $domain + "/wp-json/wp/v2/pages/472") -Method Post -Headers $headers -Body ([Text.Encoding]::UTF8.GetBytes($json)) -TimeoutSec 120 | Out-Null
Write-Host ('datos insertados en la portada (' + $frag.Length + ' bytes)')
