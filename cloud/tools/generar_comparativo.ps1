# Comparativo internacional: Peru frente a America Latina
# Fuentes: Banco Mundial (WDI), FMI (Monitor Fiscal) y J.P. Morgan (EMBI)
# Salida: web/portada/datos/comparativo.html
$ErrorActionPreference = "Stop"
$base = "D:\OpenCode_Gabriel"
$cultura = [System.Globalization.CultureInfo]::GetCultureInfo("es-ES")
$inv = [System.Globalization.CultureInfo]::InvariantCulture

$acU = [char]0x00FA
$acE = [char]0x00E9
$acI = [char]0x00ED
$acO = [char]0x00F3
$acA = [char]0x00E1

$paises = @(
  @{ c = 'PER'; n = ('Per' + $acU); b = 'pe' },
  @{ c = 'CHL'; n = 'Chile'; b = 'cl' },
  @{ c = 'COL'; n = 'Colombia'; b = 'co' },
  @{ c = 'MEX'; n = ('M' + $acE + 'xico'); b = 'mx' },
  @{ c = 'BRA'; n = 'Brasil'; b = 'br' },
  @{ c = 'ARG'; n = 'Argentina'; b = 'ar' }
)
$codigos = ($paises | ForEach-Object { $_.c }) -join ';'

function Bajar([string]$indicador, [string]$paises) {
  $url = 'https://api.worldbank.org/v2/country/' + $paises + '/indicator/' + $indicador + '?format=json&per_page=200&date=2022:2026'
  $intentos = 0
  while ($intentos -lt 3) {
    try {
      return (Invoke-RestMethod -Uri $url -Headers @{ 'User-Agent' = 'Actualidad Economica (hugogabrielamarillo.com)' } -TimeoutSec 90)
    } catch {
      $intentos++
      if ($intentos -ge 3) { throw }
      Start-Sleep -Seconds 2
    }
  }
}

function Datos($json, [string]$iso) {
  $h = @{}
  if (-not $json -or $json.Count -lt 2) { return $h }
  foreach ($f in $json[1]) {
    if ($null -eq $f.value) { continue }
    if ($f.countryiso3code -ne $iso) { continue }
    $h[[string]$f.date] = [double]$f.value
  }
  return $h
}

# ---------------------------------------------------------------- dibujo
function Render([string]$titulo, [string]$etiqueta, $items, [string]$sufijo, [int]$dec, [string]$prefijo, [string]$nota) {
  if (-not $items -or $items.Count -eq 0) { return '' }
  $max = 0.0
  foreach ($f in $items) { if ($null -ne $f.v -and [Math]::Abs($f.v) -gt $max) { $max = [Math]::Abs($f.v) } }
  if ($max -le 0) { return '' }
  $ordenado = $items | Sort-Object @{ Expression = { if ($null -eq $_.v) { -999 } else { $_.v } }; Descending = $true }
  $h = '<div class="intl-panel"><h3>' + $titulo + ' · ' + $etiqueta + '</h3>'
  foreach ($f in $ordenado) {
    $clase = 'intl-fila'
    if ($f.per) { $clase += ' per' }
    if ($f.lac) { $clase += ' lac' }
    $ancho = 0.0
    $txt = 's/d'
    if ($null -ne $f.v) {
      $ancho = [Math]::Abs($f.v) / $max * 100.0
      $txt = $prefijo + $f.v.ToString('N' + $dec, $cultura) + ' ' + $sufijo
    }
    $bandera = '<span class="intl-sinflag"></span>'
    if ($f.b) { $bandera = '<img class="intl-flag" src="https://flagcdn.com/w20/' + $f.b + '.png" alt="" loading="lazy">' }
    $h += '<div class="' + $clase + '"><span class="intl-pais">' + $bandera + '<span class="intl-nombre">' + $f.n + '</span></span><span class="intl-barra"><i style="width:' + $ancho.ToString('0.0', $inv) + '%"></i></span><span class="intl-val">' + $txt + '</span></div>'
  }
  if ($nota) { $script:notas += $nota }
  $h += '</div>'
  return $h
}

function Panel([string]$titulo, $filas, [string]$sufijo, [int]$dec, [string]$nota, [string]$prefijo = '') {
  $anio = 0
  $b = $null
  foreach ($f in $filas) { if ($f.per) { $b = $f.serie } }
  if (-not $b) { foreach ($f in $filas) { if ($f.serie -and $f.serie.Count -gt 0) { $b = $f.serie; break } } }
  if (-not $b) { return '' }
  foreach ($k in $b.Keys) { $v = [int]$k; if ($v -gt $anio) { $anio = $v } }
  if ($anio -eq 0) { return '' }
  $items = @()
  foreach ($f in $filas) {
    $v = $null
    if ($f.serie.ContainsKey([string]$anio)) { $v = $f.serie[[string]$anio] }
    $items += @{ n = $f.n; b = $f.b; v = $v; per = $f.per; lac = $f.lac }
  }
  return (Render $titulo ([string]$anio) $items $sufijo $dec $prefijo $nota)
}

function PanelJson([string]$titulo, [string]$ruta, [string]$sufijo, [int]$dec, [string]$prefijo, [string]$notaExtra) {
  if (-not (Test-Path $ruta)) { return '' }
  try { $j = Get-Content $ruta -Raw -Encoding UTF8 | ConvertFrom-Json } catch { return '' }
  $excluir = @()
  if ($j.excluir) { $excluir = @($j.excluir) }
  $items = @()
  foreach ($p in $paises) {
    if ($excluir -contains $p.c) { continue }
    $v = $null
    if ($j.valores.PSObject.Properties[$p.c]) { $v = [double]$j.valores.($p.c) }
    if ($null -eq $v) { continue }
    $items += @{ n = $p.n; b = $p.b; v = $v; per = ($p.c -eq 'PER'); lac = $false }
  }
  if ($j.valores.PSObject.Properties['LCN']) {
    $items += @{ n = ('Am' + $acE + 'rica Latina'); b = ''; v = [double]$j.valores.LCN; per = $false; lac = $true }
  }
  if ($items.Count -eq 0) { return '' }
  $etiqueta = '2026'
  if ($j.etiqueta) { $etiqueta = [string]$j.etiqueta } elseif ($j.fecha) { $etiqueta = [string]$j.fecha } elseif ($j.periodo) { $etiqueta = [string]$j.periodo }
  $nota = ''
  if ($j.nota) { $nota = [string]$j.nota }
  if ($notaExtra) { if ($nota) { $nota = $nota + ' ' + $notaExtra } else { $nota = $notaExtra } }
  return (Render $titulo $etiqueta $items $sufijo $dec $prefijo $nota)
}

# ---------------------------------------------------------------- datos
try {
  $inu = Bajar 'FP.CPI.TOTL.ZG' ($codigos + ';LCN')
  $pib = Bajar 'NY.GDP.MKTP.KD.ZG' ($codigos + ';LCN')
  $rin = Bajar 'FI.RES.TOTL.CD' $codigos
  $gdp = Bajar 'NY.GDP.MKTP.CD' $codigos
  $exp = Bajar 'TX.VAL.MRCH.CD.WT' $codigos
} catch {
  Write-Host ('aviso: no se pudo consultar el Banco Mundial: ' + $_.Exception.Message)
  exit 0
}
if (-not $inu -or $inu.Count -lt 2) { Write-Host 'aviso: respuesta inesperada'; exit 0 }

$actualizado = '2026'
try {
  $d = [datetime]::Parse([string]$inu[0].lastupdated)
  $meses = @('enero','febrero','marzo','abril','mayo','junio','julio','agosto','setiembre','octubre','noviembre','diciembre')
  $actualizado = $meses[$d.Month - 1] + ' de ' + $d.Year
} catch { }

$filasInu = @(); $filasPib = @()
foreach ($p in $paises) {
  $filasInu += @{ n = $p.n; b = $p.b; per = ($p.c -eq 'PER'); lac = $false; serie = (Datos $inu $p.c) }
  $filasPib += @{ n = $p.n; b = $p.b; per = ($p.c -eq 'PER'); lac = $false; serie = (Datos $pib $p.c) }
}
$filasInu += @{ n = ('Am' + $acE + 'rica Latina'); b = ''; per = $false; lac = $true; serie = (Datos $inu 'LCN') }
$filasPib += @{ n = ('Am' + $acE + 'rica Latina'); b = ''; per = $false; lac = $true; serie = (Datos $pib 'LCN') }

function EnMilesMillones($h) {
  $o = @{}
  foreach ($k in $h.Keys) { $o[$k] = $h[$k] / 1000000000.0 }
  return $o
}

$filasRin = @(); $filasExp = @(); $filasRinPib = @()
foreach ($p in $paises) {
  $filasRin += @{ n = $p.n; b = $p.b; per = ($p.c -eq 'PER'); lac = $false; serie = (EnMilesMillones (Datos $rin $p.c)) }
  $filasExp += @{ n = $p.n; b = $p.b; per = ($p.c -eq 'PER'); lac = $false; serie = (EnMilesMillones (Datos $exp $p.c)) }
  $sr = Datos $rin $p.c; $sg = Datos $gdp $p.c
  $h = @{}
  foreach ($k in $sr.Keys) { if ($sg.ContainsKey($k) -and $sg[$k] -gt 0) { $h[$k] = $sr[$k] / $sg[$k] * 100.0 } }
  $filasRinPib += @{ n = $p.n; b = $p.b; per = ($p.c -eq 'PER'); lac = $false; serie = $h }
}

# ---------------------------------------------------------------- armado
$titulo = 'C' + $acO + 'mo est' + $acA + ' el Per' + $acU + ' frente a la regi' + $acO + 'n'
$bajada = 'Los term' + $acO + 'metros para ubicar la econom' + $acI + 'a peruana en Am' + $acE + 'rica Latina: precios, actividad, reservas, exportaciones, deuda y riesgo pa' + $acI + 's. Los pa' + $acI + 'ses se ordenan de mayor a menor.'
$notas = @()

$html = '<div class="cifras-intl">' + "`n" +
  '<h2 class="intl-tit">' + $titulo + '</h2>' + "`n" +
  '<p class="intl-sub">' + $bajada + '</p>' + "`n" +
  '<div class="intl-grid">' + "`n" +
  (Panel ('Inflaci' + $acO + 'n anual') $filasInu '%' 1 '') + "`n" +
  (Panel 'Crecimiento del PIB' $filasPib '%' 1 '') + "`n" +
  (Panel 'Reservas internacionales' $filasRin 'mil M' 1 '' 'US$ ') + "`n" +
  (Panel 'Reservas sobre el PIB' $filasRinPib '%' 1 '') + "`n" +
  (Panel 'Exportaciones de bienes' $filasExp 'mil M' 1 '' 'US$ ') + "`n" +
  (PanelJson ('Deuda p' + $acU + 'blica') (Join-Path $base 'web\portada\datos\deuda_comparada.json') '%' 1 '' '') + "`n" +
  (PanelJson ('Riesgo pa' + $acI + 's (EMBI)') (Join-Path $base 'web\portada\datos\riesgo_pais.json') 'pb' 0 '' '') + "`n" +
  '</div>' + "`n" +
  '<p class="intl-fuente">Fuentes: Banco Mundial, Indicadores del Desarrollo Mundial (actualizaci' + $acO + 'n de ' + $actualizado + '), para inflaci' + $acO + 'n, crecimiento, reservas y exportaciones; FMI, Monitor Fiscal de octubre de 2025, para deuda p' + $acU + 'blica; J.P. Morgan, EMBI Global Diversified difundido por el Banco Central de la Rep' + $acU + 'blica Dominicana, para riesgo pa' + $acI + 's. La inflaci' + $acO + 'n es la variaci' + $acO + 'n anual del ' + $acI + 'ndice de precios al consumidor; el crecimiento, la variaci' + $acO + 'n anual del PIB en volumen; las reservas incluyen el oro; las exportaciones son de mercanc' + $acI + 'as en d' + $acO + 'lares corrientes.</p>' + "`n" +
  $(if ($notas.Count -gt 0) { '<p class="intl-fuente">Precisiones: ' + ($notas -join ' ') + '</p>' + "`n" } else { '' }) +
  '</div>'

$css = @"
<style>
.cifras-intl{background:#FFFFFF;border:1px solid #E2DCCB;border-radius:12px;padding:22px 24px 18px;margin:0 0 26px;}
.cifras-intl .intl-tit{font-family:Georgia,serif;font-size:24px;margin:0 0 6px;padding-bottom:8px;border-bottom:2px solid #2E6B3E;}
.cifras-intl .intl-sub{font-size:15px;line-height:1.6;color:#3E4A42;margin:0 0 18px;max-width:660px;}
.cifras-intl .intl-grid{display:grid;grid-template-columns:1fr 1fr;gap:26px 34px;}
.cifras-intl .intl-panel h3{font-family:Georgia,serif;font-size:16px;margin:0 0 10px;color:#14231A;}
.cifras-intl .intl-fila{display:grid;grid-template-columns:118px 1fr 104px;align-items:center;gap:12px;padding:3px 0;}
.cifras-intl .intl-pais{display:flex;align-items:center;gap:7px;font-size:13px;color:#3E4A42;min-width:0;}
.cifras-intl .intl-nombre{white-space:nowrap;overflow:hidden;text-overflow:ellipsis;}
.cifras-intl .intl-flag{width:17px;height:12px;object-fit:cover;border-radius:2px;flex:none;box-shadow:0 0 0 1px rgba(0,0,0,.12);}
.cifras-intl .intl-sinflag{width:17px;height:12px;flex:none;}
.cifras-intl .intl-barra{background:#EFF3EA;border-radius:4px;height:14px;overflow:hidden;}
.cifras-intl .intl-barra i{display:block;height:100%;background:#A9BE93;border-radius:4px;}
.cifras-intl .intl-val{font-family:"Archivo",Arial,sans-serif;font-variant-numeric:tabular-nums;font-size:12px;text-align:right;color:#3E4A42;white-space:nowrap;}
.cifras-intl .per .intl-pais{font-weight:700;color:#14231A;}
.cifras-intl .per .intl-barra i{background:#2E6B3E;}
.cifras-intl .per .intl-val{font-weight:700;color:#14231A;}
.cifras-intl .lac .intl-pais{font-style:italic;color:#7A6F55;}
.cifras-intl .lac .intl-barra i{background:#D8CDB0;}
.cifras-intl .intl-nota{font-size:11px;color:#8A7F63;margin:8px 0 0;line-height:1.45;}
.cifras-intl .intl-fuente{font-size:12px;color:#7A6F55;margin:16px 0 0;line-height:1.5;}
@media (max-width:760px){.cifras-intl .intl-grid{grid-template-columns:1fr;gap:20px;}}
</style>
"@

$salida = Join-Path $base "web\portada\datos\comparativo.html"
[IO.File]::WriteAllText($salida, ($css + "`n" + $html), (New-Object Text.UTF8Encoding($false)))
Write-Host ('comparativo generado: ' + (Get-Item $salida).Length + ' bytes')
