# Refresca la franja de tipo de cambio de la portada (una sola copia del CSS)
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
$cultura = [System.Globalization.CultureInfo]::GetCultureInfo("es-ES")
$o = [string][char]0x00F3

function SerieBcrp([string]$codigo, [int]$dias) {
  $hoy = Get-Date
  $ini = $hoy.AddDays(-$dias).ToString("yyyy-MM-dd")
  $fin = $hoy.ToString("yyyy-MM-dd")
  $r = Invoke-RestMethod -Uri ("https://estadisticas.bcrp.gob.pe/estadisticas/series/api/" + $codigo + "/json/" + $ini + "/" + $fin) -TimeoutSec 30
  $vals = @()
  foreach ($p in $r.periods) { if ($p.values[0] -and $p.values[0] -ne "n.d.") { $vals += ,@($p.name, [double]$p.values[0]) } }
  return $vals
}
function Ult($arr, $n) { return $arr[@($arr).Count - $n] }
function Fmt([double]$v, [int]$d) { return $v.ToString("N" + $d, $cultura) }

$d = SerieBcrp "PD04638PD" 15
$eurUsd = SerieBcrp "PD04699XD" 15
$div = Invoke-RestMethod -Uri "https://open.er-api.com/v6/latest/USD" -TimeoutSec 30
$pen = [double]$div.rates.PEN
$penPorEur = (Ult $d 1)[1] * (Ult $eurUsd 1)[1]
$sBrl = $pen / [double]$div.rates.BRL
$sCny = $pen / [double]$div.rates.CNY
$sClp = 1000 * $pen / [double]$div.rates.CLP

$b = 'https://flagcdn.com/w20/'
function Item([string]$band, [string]$nombre, [string]$valor, [string]$id, [string]$extra) {
  return '<div class="ae-fx-item"><div class="ae-fx-top"><img class="ae-flag" src="' + $b + $band + '.png" alt=""><span class="k">' + $nombre + '</span></div><div class="ae-mercado-dato" id="ae-' + $id + '">' + $valor + '</div><span class="ae-unit">' + $extra + '</span></div>'
}

$strip = '<div class="ae-fx-strip"><div class="ae-fx-lbl">Tipo de cambio</div>' +
(Item 'us' ('D' + $o + 'lar') ('S/ ' + (Fmt (Ult $d 1)[1] 2)) 'dolar' '') +
(Item 'eu' 'Euro' ('S/ ' + (Fmt $penPorEur 2)) 'euro' '') +
(Item 'br' 'Real' ('S/ ' + (Fmt $sBrl 2)) 'brl' '') +
(Item 'cn' 'Yuan' ('S/ ' + (Fmt $sCny 2)) 'cny' '') +
(Item 'cl' 'Peso chileno' ('S/ ' + (Fmt $sClp 2)) 'clp' 'por 1.000') +
'<a class="ae-conv" href="https://hugogabrielamarillo.com/conversor-de-divisas/">Convertir ' + [char]0x2192 + '</a>' +
'</div>'

$css = '.ae-fx-strip{display:flex;align-items:center;justify-content:space-between;gap:14px;flex-wrap:nowrap;overflow-x:auto;background:#EDF1E6;border:1px solid #DDE3D2;border-radius:10px;padding:14px 24px;margin:0 0 22px;}' + "`n" +
'.ae-fx-lbl{display:flex;align-items:center;gap:10px;font-family:Georgia,serif;font-size:15px;font-weight:700;color:#14231A;text-transform:uppercase;white-space:nowrap;flex:none;}' + "`n" +
'.ae-fx-lbl::before{content:"";width:6px;height:26px;background:#2E6B3E;border-radius:2px;display:inline-block;}' + "`n" +
'.ae-fx-item{display:grid;grid-template-rows:16px 26px 14px;row-gap:1px;justify-items:center;align-content:center;flex:1 1 0;min-width:0;}' + "`n" +
'.ae-fx-top{display:flex;align-items:center;justify-content:center;gap:6px;height:16px;overflow:hidden;}' + "`n" +
'.ae-flag{width:17px;height:12px;object-fit:cover;border-radius:2px;display:block;box-shadow:0 0 0 1px rgba(0,0,0,.12);flex:none;}' + "`n" +
'.ae-fx-item .k{font-size:12px;color:#5C675E;white-space:nowrap;line-height:1;}' + "`n" +
'.ae-fx-item .ae-mercado-dato{font-family:"Archivo",Arial,sans-serif;font-variant-numeric:tabular-nums;font-size:21px;font-weight:600;color:#14231A;white-space:nowrap;line-height:26px;}' + "`n" +
'.ae-unit{font-size:10px;color:#7A6F55;line-height:14px;text-align:center;white-space:nowrap;}' + "`n" +
'.ae-conv{font-size:13px;font-weight:600;color:#2E6B3E;text-decoration:none;white-space:nowrap;border-bottom:1px solid #66C96D;padding-bottom:2px;flex:none;}' + "`n" +
'.ae-conv:hover{color:#14231A;}' + "`n" +
'@media (max-width:1100px){.ae-fx-strip{gap:10px;padding:12px 16px;}.ae-fx-item .ae-mercado-dato{font-size:18px;}.ae-fx-item{grid-template-rows:16px 24px 14px;}.ae-fx-item .ae-mercado-dato{line-height:24px;}}' + "`n" +
'@media (max-width:760px){.ae-fx-strip{flex-wrap:wrap;justify-content:flex-start;gap:12px 26px;}.ae-fx-item{flex:0 0 auto;}}' + "`n"

$p = Invoke-RestMethod -Uri ("https://" + $domain + "/wp-json/wp/v2/pages/472?context=edit") -Headers $headers -TimeoutSec 60
$c = [string]$p.content.raw

# quitar el CSS anterior de la franja (evita que se acumule en cada pasada)
$c = [regex]::Replace($c, '<style id="ae-fx-css">[\s\S]*?</style>', '')

$i = $c.IndexOf('<div class="ae-fx-strip">')
if ($i -lt 0) { Write-Host 'no encontre la franja'; exit 1 }
$inicio = $c.LastIndexOf('<!-- wp:html -->', $i)
if ($inicio -lt 0 -or ($i - $inicio) -gt 40) { $inicio = $i }
$pos = $i + '<div class="ae-fx-strip">'.Length
$depth = 1
while ($depth -gt 0 -and $pos -lt $c.Length) {
  $oo = $c.IndexOf('<div', $pos)
  $cl = $c.IndexOf('</div>', $pos)
  if ($cl -lt 0) { break }
  if ($oo -ge 0 -and $oo -lt $cl) { $depth++; $pos = $oo + 4 } else { $depth--; $pos = $cl + 6 }
}
$fin = $pos
$cierre = $c.IndexOf('<!-- /wp:html -->', $fin)
if ($cierre -ge 0 -and ($cierre - $fin) -lt 40) { $fin = $cierre + 15 }

$bloque = '<!-- wp:html -->' + $strip + '<style id="ae-fx-css">' + $css + '</style>' + '<!-- /wp:html -->'
$c = $c.Substring(0, $inicio) + $bloque + $c.Substring($fin)

$json = @{ content = $c } | ConvertTo-Json -Depth 5 -Compress
Invoke-RestMethod -Uri ("https://" + $domain + "/wp-json/wp/v2/pages/472") -Method Post -Headers $headers -Body ([Text.Encoding]::UTF8.GetBytes($json)) -TimeoutSec 90 | Out-Null
Write-Host ('franja rehecha | dolar ' + (Fmt (Ult $d 1)[1] 2) + ' | euro ' + (Fmt $penPorEur 2))
