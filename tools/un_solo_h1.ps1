# Deja un solo H1 por pagina: el encabezado del sitio pasa a div
$ErrorActionPreference = "Stop"
$base = Split-Path -Parent $PSScriptRoot
$domain = ([IO.File]::ReadAllText((Join-Path $base "tools\domain.txt"))).Trim()
$usuario = "hugogabrielac"
if (Test-Path (Join-Path $base ".secrets\wordpress_usuario.txt")) {
  $u = ([IO.File]::ReadAllText((Join-Path $base ".secrets\wordpress_usuario.txt"))).Trim()
  if ($u) { $usuario = $u }
}
$pass = ([IO.File]::ReadAllText((Join-Path $base ".secrets\wordpress_app_password.txt"))).Trim()
$basico = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("$usuario`:$pass"))
$headers = @{ "Authorization" = "Basic $basico"; "Content-Type" = "application/json; charset=utf-8"; "User-Agent" = "Actualidad Economica" }

$o = [char]0x00F3
$a = [char]0x00E1
$viejo = '<h1 class="ae-titulo">Actualidad Econ' + $o + 'mica</h1>'
$nuevo = '<div class="ae-titulo">Actualidad Econ' + $o + 'mica</div>'

foreach ($slug in @('page','archive','single')) {
  $uri = 'https://' + $domain + '/wp-json/wp/v2/templates/booknest//' + $slug
  $t = Invoke-RestMethod -Uri ($uri + '?context=edit') -Headers $headers -TimeoutSec 60
  $c = [string]$t.content.raw
  if ($c.Contains($viejo)) {
    $c = $c.Replace($viejo, $nuevo)
    $json = @{ content = $c } | ConvertTo-Json -Depth 5 -Compress
    Invoke-RestMethod -Uri $uri -Method Post -Headers $headers -Body ([Text.Encoding]::UTF8.GetBytes($json)) -TimeoutSec 60 | Out-Null
    Write-Host ('plantilla ' + $slug + ': encabezado a div')
  } else {
    Write-Host ('plantilla ' + $slug + ': sin cambios')
  }
}

$busq = Invoke-RestMethod -Uri ('https://' + $domain + '/wp-json/wp/v2/pages?slug=analisis-economico&context=edit') -Headers $headers -TimeoutSec 60
if (@($busq).Count -gt 0) {
  $pg = $busq[0]
  $c = [string]$pg.content.raw
  $h1 = '<h1 class="t">An' + $a + 'lisis Econ' + $o + 'mico</h1>'
  if ($c.Contains($h1)) {
    $c = $c.Replace($h1, '<div class="t">An' + $a + 'lisis Econ' + $o + 'mico</div>')
    $json = @{ content = $c } | ConvertTo-Json -Depth 5 -Compress
    Invoke-RestMethod -Uri ('https://' + $domain + '/wp-json/wp/v2/pages/' + $pg.id) -Method Post -Headers $headers -Body ([Text.Encoding]::UTF8.GetBytes($json)) -TimeoutSec 90 | Out-Null
    Write-Host 'analisis-economico: h1 del contenido a div'
  } else {
    Write-Host 'analisis-economico: sin cambios'
  }
}
