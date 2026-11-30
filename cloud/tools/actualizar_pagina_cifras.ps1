# Reconstruye "Peru en cifras" con graficos correctos y sin caracteres problematicos
$ErrorActionPreference = "Stop"
$base = Split-Path -Parent $PSScriptRoot
$domain = $env:WP_DOMAIN
if (-not $domain) { $domain = ([IO.File]::ReadAllText((Join-Path $base "tools\domain.txt"))).Trim() }
$usuario = "hugogabrielac"
$rutaUsuario = Join-Path $base ".secrets\wordpress_usuario.txt"
if (Test-Path $rutaUsuario) {
  $u = ([IO.File]::ReadAllText($rutaUsuario)).Trim()
  if ($u) { $usuario = $u }
}
$pass = $env:WP_APP_PASSWORD
if (-not $pass) { $pass = ([IO.File]::ReadAllText((Join-Path $base ".secrets\wordpress_app_password.txt"))).Trim() }
$basico = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("$usuario`:$pass"))
$headers = @{ "Authorization" = "Basic $basico"; "Content-Type" = "application/json; charset=utf-8"; "User-Agent" = "Actualidad Economica (h----------.com)" }
$cultura = [System.Globalization.CultureInfo]::GetCultureInfo("es-ES")
$o = [string][char]0x00F3; $i = [string][char]0x00ED; $a = [string][char]0x00E1; $u2 = [string][char]0x00FA

function Serie([string]$codigo, [int]$dias) {
  $hoy = Get-Date
  $ini = $hoy.AddDays(-$dias).ToString("yyyy-MM-dd")
  $fin = $hoy.ToString("yyyy-MM-dd")
  $r = Invoke-RestMethod -Uri ("https://estadisticas.bcrp.gob.pe/estadisticas/series/api/" + $codigo + "/json/" + $ini + "/" + $fin) -TimeoutSec 40
  $vals = New-Object System.Collections.ArrayList
  foreach ($p in $r.periods) { if ($p.values[0] -and $p.values[0] -ne "n.d.") { [void]$vals.Add([double]$p.values[0]) } }
  return $vals
}
function Fmt([double]$v, [int]$d) { return $v.ToString("N" + $d, $cultura) }
function Ult($v) { return [double]$v[$v.Count - 1] }
function Ultimos($v, [int]$n) {
  $r = @()
  $ini = [Math]::Max(0, $v.Count - $n)
  for ($k = $ini; $k -lt $v.Count; $k++) { $r += [double]$v[$k] }
  return $r
}
function Spark($vals, [int]$alto = 44, [int]$ancho = 260) {
  if ($vals.Count -lt 2) { return '' }
  $min = ($vals | Measure-Object -Minimum).Minimum
  $max = ($vals | Measure-Object -Maximum).Maximum
  if ($max -eq $min) { $max = $min + 1 }
  $puntos = @()
  for ($k = 0; $k -lt $vals.Count; $k++) {
    $x = [Math]::Round(($k / ($vals.Count - 1)) * $ancho, 1)
    $y = [Math]::Round($alto - (($vals[$k] - $min) / ($max - $min)) * ($alto - 8) - 4, 1)
    $puntos += ($x.ToString([System.Globalization.CultureInfo]::InvariantCulture) + ',' + $y.ToString([System.Globalization.CultureInfo]::InvariantCulture))
  }
  return '<svg viewBox="0 0 ' + $ancho + ' ' + $alto + '" width="100%" height="' + $alto + '" preserveAspectRatio="none"><polyline fill="none" stroke="#2E6B3E" stroke-width="2" points="' + ($puntos -join ' ') + '"/></svg>'
}

$dolar = Serie "PD04638PD" 420
$euroUsd = Serie "PD04699XD" 60
$inf = Serie "PN01273PM" 420
$tasa = Serie "PD12301MD" 240
$rie = Serie "PD43663XD" 120
$rin = Serie "PD04650MD" 120
$pbi = Serie "PN02507AQ" 1100
$des = Serie "PN38063GM" 420
$fis = Serie "PN39524FM" 420
$exp = Serie "PN38714BM" 900
$div = Invoke-RestMethod -Uri "https://open.er-api.com/v6/latest/USD" -TimeoutSec 30
$pen = [double]$div.rates.PEN

$tarjetas = @()
$tarjetas += @{ t = 'D' + $o + 'lar (S/ por USD)'; v = 'S/ ' + (Fmt (Ult $dolar) 2); ch = (Spark (Ultimos $dolar 20)); f = 'BCRP - serie PD04638PD' }
$tarjetas += @{ t = 'Euro (S/ por EUR)'; v = 'S/ ' + (Fmt ((Ult $dolar) * (Ult $euroUsd)) 2); ch = ''; f = 'BCRP - PD04699XD por PD04638PD' }
$tarjetas += @{ t = 'Real (S/ por BRL)'; v = 'S/ ' + (Fmt ($pen / [double]$div.rates.BRL) 2); ch = ''; f = 'Tipo de mercado' }
$tarjetas += @{ t = 'Yuan (S/ por CNY)'; v = 'S/ ' + (Fmt ($pen / [double]$div.rates.CNY) 2); ch = ''; f = 'Tipo de mercado' }
$tarjetas += @{ t = 'Peso chileno (S/ por 1.000)'; v = 'S/ ' + (Fmt (1000 * $pen / [double]$div.rates.CLP) 2); ch = ''; f = 'Tipo de mercado' }
$tarjetas += @{ t = 'Inflaci' + $o + 'n 12 meses'; v = (Fmt (Ult $inf) 2) + ' %'; ch = (Spark (Ultimos $inf 12)); f = 'BCRP - serie PN01273PM' }
$tarjetas += @{ t = 'Tasa de referencia BCRP'; v = (Fmt (Ult $tasa) 2) + ' %'; ch = (Spark (Ultimos $tasa 14)); f = 'BCRP - serie PD12301MD' }
$tarjetas += @{ t = 'Riesgo pa' + $i + 's (EMBI)'; v = (Fmt (Ult $rie) 0) + ' pb'; ch = (Spark (Ultimos $rie 20)); f = 'BCRP - serie PD43663XD' }
$tarjetas += @{ t = 'Reservas internacionales'; v = 'US$ ' + (Fmt (Ult $rin) 0) + ' M'; ch = (Spark (Ultimos $rin 20)); f = 'BCRP - serie PD04650MD' }
$tarjetas += @{ t = 'PBI (var. anual)'; v = (Fmt (Ult $pbi) 1) + ' %'; ch = (Spark (Ultimos $pbi 10)); f = 'BCRP - serie PN02507AQ' }
$tarjetas += @{ t = 'Desempleo (Lima)'; v = (Fmt (Ult $des) 1) + ' %'; ch = (Spark (Ultimos $des 12)); f = 'BCRP - serie PN38063GM' }
$tarjetas += @{ t = 'Exportaciones (millones US$)'; v = 'US$ ' + (Fmt (Ult $exp) 0); ch = (Spark (Ultimos $exp 12)); f = 'BCRP - serie PN38714BM' }
$tarjetas += @{ t = 'Resultado fiscal (% del PBI)'; v = (Fmt (Ult $fis) 1) + ' %'; ch = (Spark (Ultimos $fis 12)); f = 'BCRP - serie PN39524FM' }

# Deuda publica: dato anual/manual desde archivo de configuracion
$deudaVal = $null; $deudaPeriodo = ''; $deudaFuente = ''
try {
  $rutaDeuda = Join-Path $base 'web\portada\datos\deuda_publica.json'
  if (Test-Path $rutaDeuda) {
    $dj = Get-Content $rutaDeuda -Raw -Encoding UTF8 | ConvertFrom-Json
    $deudaVal = [double]$dj.valor
    $deudaPeriodo = [string]$dj.periodo
    $deudaFuente = [string]$dj.fuente
  }
} catch { }
if ($null -ne $deudaVal) {
  $tarjetas += @{ t = ('Deuda p' + $u2 + 'blica (% del PBI)'); v = (Fmt $deudaVal 1) + ' %'; ch = ''; f = ($deudaFuente + ' - ' + $deudaPeriodo) }
}

# --- comparativo internacional (va arriba, antes de las tarjetas) ---
$bloqueComp = ''
$rutaComp = Join-Path $base 'web\portada\datos\comparativo.html'
if (Test-Path $rutaComp) {
  $fragComp = [IO.File]::ReadAllText($rutaComp, [Text.Encoding]::UTF8)
  $bloqueComp = '<!-- wp:html -->' + $fragComp + '<!-- /wp:html -->'
  Write-Host 'comparativo internacional incluido'
} else {
  Write-Host 'aviso: falta comparativo.html'
}

$html = '<div class="cifras-intro"><p>Los indicadores que sigue esta p' + $a + 'gina, con su serie reciente y la fuente original. Se actualizan de forma autom' + $a + 'tica con datos del Banco Central de Reserva del Per' + $u2 + ' y de los tipos de referencia internacionales.</p></div>'
$html += $bloqueComp
$html += '<div class="cifras-grid">'
foreach ($t in $tarjetas) {
  $html += '<div class="cifras-card"><div class="ct">' + $t.t + '</div><div class="cv">' + $t.v + '</div>' + $(if ($t.ch) { '<div class="cg">' + $t.ch + '</div>' } else { '' }) + '<div class="cf">' + $t.f + '</div></div>'
}
$html += '</div>'

# --- CSV descargable ---
$filas = @()
$filas += 'indicador;valor;fuente;actualizado'
foreach ($t in $tarjetas) {
  $filas += ($t.t + ';' + $t.v + ';' + $t.f + ';' + (Get-Date).ToString('yyyy-MM-dd'))
}
$csv = ($filas -join "`r`n")
$rutaCsv = Join-Path $base 'web\portada\datos\peru-en-cifras.csv'
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $rutaCsv) | Out-Null
[IO.File]::WriteAllText($rutaCsv, $csv, (New-Object Text.UTF8Encoding($true)))
$urlCsv = 'https://raw.githubusercontent.com/HugoGabrielAC/actualidad-economica-bot/main/web/portada/datos/peru-en-cifras.csv'
try {
  $bytes = [IO.File]::ReadAllBytes($rutaCsv)
  $hSubida = @{
    'Authorization' = 'Basic ' + $basico
    'Content-Disposition' = 'attachment; filename="peru-en-cifras.csv"'
    'Content-Type' = 'text/csv'
    'User-Agent' = 'Actualidad Economica (h----------.com)'
  }
  $media = Invoke-RestMethod -Uri ('https://' + $domain + '/wp-json/wp/v2/media') -Method Post -Headers $hSubida -Body $bytes -TimeoutSec 90
  if ($media.source_url) { $urlCsv = [string]$media.source_url }
} catch { }
$html += '<div class="cifras-descarga"><a href="' + $urlCsv + '" download>Descargar datos (CSV) ' + [char]0x2193 + '</a></div>'
$html += '<p class="cifras-conv"><a href="https://hugogabrielamarillo.com/conversor-de-divisas/">Convertir divisas con el tipo de cambio de hoy ' + [char]0x2192 + '</a></p>'

# --- mapa interactivo de pobreza por departamento (fragmento generado aparte) ---
$rutaMapa = Join-Path $base 'web\portada\datos\mapa_pobreza.html'
if (Test-Path $rutaMapa) {
  $fragMapa = [IO.File]::ReadAllText($rutaMapa, [Text.Encoding]::UTF8)
  $html += '<!-- wp:html -->' + $fragMapa + '<!-- /wp:html -->'
  Write-Host 'mapa de pobreza incluido'
} else {
  Write-Host 'aviso: falta mapa_pobreza.html'
}


$html += '<p class="cifras-nota">' + [char]0x00DA + 'ltima actualizaci' + $o + 'n: ' + (Get-Date).ToString("dd/MM/yyyy HH:mm") + '. Las series hist' + $o + 'ricas y los metadatos se consultan en el portal del BCRP.</p>'

$css = '.cifras-intro{font-size:17px;line-height:1.7;color:#2A352E;margin:0 0 22px;max-width:860px;}' + "`n" +
'.cifras-grid{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:16px;}' + "`n" +
'.cifras-card{background:#FFFFFF;border:1px solid #E2DCCB;border-radius:12px;padding:16px 18px 14px;}' + "`n" +
'.cifras-card .ct{font-size:13px;letter-spacing:.04em;text-transform:uppercase;color:#7A6F55;font-weight:700;margin:0 0 6px;}' + "`n" +
'.cifras-card .cv{font-family:"Archivo",Arial,sans-serif;font-variant-numeric:tabular-nums;font-size:28px;font-weight:600;color:#14231A;line-height:1.1;}' + "`n" +
'.cifras-card .cg{margin:10px 0 4px;}' + "`n" +
'.cifras-card .cf{font-size:11px;color:#8A7F63;margin-top:6px;}' + "`n" +
'.cifras-descarga{margin:18px 0 0;}' + "`n" +
'.cifras-descarga a{display:inline-block;font-size:14px;font-weight:600;color:#2E6B3E;text-decoration:none;border:1px solid #66C96D;border-radius:8px;padding:8px 14px;}' + "`n" +
'.cifras-descarga a:hover{background:#66C96D;color:#FFFFFF;}' + "`n" +
'.cifras-conv{margin:14px 0 0;}
.cifras-conv a{font-size:14px;font-weight:600;color:#2E6B3E;text-decoration:none;border-bottom:1px solid #66C96D;}
.cifras-nota{font-size:12px;color:#8A7F63;margin:22px 0 0;font-style:italic;}' + "`n" +
'@media (max-width:900px){.cifras-grid{grid-template-columns:1fr 1fr;}}' + "`n" +
'@media (max-width:600px){.cifras-grid{grid-template-columns:1fr;}}' + "`n"

$contenido = '<style>' + $css + '</style>' + $html

$busq = Invoke-RestMethod -Uri ("https://" + $domain + "/wp-json/wp/v2/pages?slug=peru-en-cifras") -Headers $headers -TimeoutSec 60
if (@($busq).Count -eq 0) { Write-Host 'no encontre la pagina'; exit 1 }
$id = $busq[0].id
$json = @{ content = $contenido } | ConvertTo-Json -Depth 5 -Compress
$resp = Invoke-RestMethod -Uri ("https://" + $domain + "/wp-json/wp/v2/pages/" + $id) -Method Post -Headers $headers -Body ([Text.Encoding]::UTF8.GetBytes($json)) -TimeoutSec 90
Write-Host ('pagina actualizada: ' + $resp.link + ' (id ' + $id + ')')
