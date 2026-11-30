# Comparativo internacional: Peru frente a America Latina (Banco Mundial, WDI)
# Salida: web/portada/datos/comparativo.html
$ErrorActionPreference = "Stop"
$base = "D:\OpenCode_Gabriel"
$cultura = [System.Globalization.CultureInfo]::GetCultureInfo("es-ES")

$acU = [char]0x00FA   # u acentuada
$acA = [char]0x00E1   # a acentuada
$acE = [char]0x00E9   # e acentuada
$acI = [char]0x00ED   # i acentuada
$acO = [char]0x00F3   # o acentuada

$paises = @(
  @{ c = 'PER'; n = ('Per' + $acU); b = 'pe' },
  @{ c = 'CHL'; n = 'Chile'; b = 'cl' },
  @{ c = 'COL'; n = 'Colombia'; b = 'co' },
  @{ c = 'MEX'; n = ('M' + $acE + 'xico'); b = 'mx' },
  @{ c = 'BRA'; n = 'Brasil'; b = 'br' },
  @{ c = 'ARG'; n = 'Argentina'; b = 'ar' },
  @{ c = 'LCN'; n = ('Am' + $acE + 'rica Latina'); b = '' }
)
$codigos = ($paises | ForEach-Object { $_.c }) -join ';'

function Bajar([string]$indicador) {
  $url = 'https://api.worldbank.org/v2/country/' + $codigos + '/indicator/' + $indicador + '?format=json&per_page=400&date=2022:2026'
  $r = Invoke-RestMethod -Uri $url -Headers @{ 'User-Agent' = 'Actualidad Economica (hugogabrielamarillo.com)' } -TimeoutSec 45
  return $r
}

function Datos($json, [string]$iso) {
  $h = @{}
  foreach ($f in $json[1]) {
    if ($null -eq $f.value) { continue }
    if ($f.countryiso3code -ne $iso) { continue }
    $h[[string]$f.date] = [double]$f.value
  }
  return $h
}

function Bloque($json, [string]$titulo, [string]$sufijo, [int]$dec) {
  $series = @{}
  foreach ($p in $paises) { $series[$p.c] = Datos $json $p.c }
  # ultimo anio con dato de Peru
  $anio = 0
  foreach ($k in $series['PER'].Keys) { $v = [int]$k; if ($v -gt $anio) { $anio = $v } }
  if ($anio -eq 0) { return '' }
  $filas = @()
  foreach ($p in $paises) {
    $v = $null
    if ($series[$p.c].ContainsKey([string]$anio)) { $v = $series[$p.c][[string]$anio] }
    $filas += @{ n = $p.n; b = $p.b; v = $v; per = ($p.c -eq 'PER'); lac = ($p.c -eq 'LCN') }
  }
  $max = 0.0
  foreach ($f in $filas) { if ($null -ne $f.v -and [Math]::Abs($f.v) -gt $max) { $max = [Math]::Abs($f.v) } }
  if ($max -le 0) { $max = 1.0 }
  $ordenado = $filas | Sort-Object @{ Expression = { if ($null -eq $_.v) { -999 } else { $_.v } }; Descending = $true }

  $html = '<div class="intl-panel"><h3>' + $titulo + ', ' + $anio + '</h3>'
  foreach ($f in $ordenado) {
    $clase = 'intl-fila'
    if ($f.per) { $clase += ' per' }
    if ($f.lac) { $clase += ' lac' }
    $ancho = 0.0
    $txt = 's/d'
    if ($null -ne $f.v) {
      $ancho = [Math]::Abs($f.v) / $max * 100.0
      $txt = $f.v.ToString('N' + $dec, $cultura) + ' ' + $sufijo
    }
    $html += '<div class="' + $clase + '"><span class="intl-pais">' + $(if ($f.b) { '<img class="intl-flag" src="https://flagcdn.com/w20/' + $f.b + '.png" alt="" loading="lazy">' } else { '<span class="intl-sinflag"></span>' }) + '<span class="intl-nombre">' + $f.n + '</span></span><span class="intl-barra"><i style="width:' + $ancho.ToString('0.0', [System.Globalization.CultureInfo]::InvariantCulture) + '%"></i></span><span class="intl-val">' + $txt + '</span></div>'
  }
  $html += '</div>'
  return $html
}

try {
  $inu = Bajar 'FP.CPI.TOTL.ZG'
  $pib = Bajar 'NY.GDP.MKTP.KD.ZG'
} catch {
  Write-Host ('aviso: no se pudo consultar el Banco Mundial: ' + $_.Exception.Message)
  exit 0
}
if (-not $inu -or -not $pib -or $inu.Count -lt 2 -or $pib.Count -lt 2) { Write-Host 'aviso: respuesta inesperada'; exit 0 }

$actualizado = ''
try {
  $d = [datetime]::Parse([string]$inu[0].lastupdated)
  $meses = @('enero','febrero','marzo','abril','mayo','junio','julio','agosto','setiembre','octubre','noviembre','diciembre')
  $actualizado = $meses[$d.Month - 1] + ' de ' + $d.Year
} catch { $actualizado = '2026' }

$titulo = 'C' + $acO + 'mo est' + $acA + ' el Per' + $acU + ' frente a la regi' + $acO + 'n'
$bajada = 'Dos term' + $acO + 'metros para ubicar la econom' + $acI + 'a peruana en Am' + $acE + 'rica Latina: cu' + $acA + 'nto suben los precios y cu' + $acA + 'nto crece la actividad. Los pa' + $acI + 'ses se ordenan de mayor a menor.'

$html = '<div class="cifras-intl">' + "`n" +
  '<h2 class="intl-tit">' + $titulo + '</h2>' + "`n" +
  '<p class="intl-sub">' + $bajada + '</p>' + "`n" +
  '<div class="intl-grid">' + "`n" +
  (Bloque $inu ('Inflaci' + $acO + 'n anual') '%' 1) + "`n" +
  (Bloque $pib ('Crecimiento del PIB') '%' 1) + "`n" +
  '</div>' + "`n" +
  '<p class="intl-fuente">Fuente: Banco Mundial, Indicadores del Desarrollo Mundial (actualizaci' + $acO + 'n de ' + $actualizado + '). La inflaci' + $acO + 'n es la variaci' + $acO + 'n anual del ' + $acI + 'ndice de precios al consumidor; el crecimiento, la variaci' + $acO + 'n anual del PIB en volumen.</p>' + "`n" +
  '</div>'

$css = @"
<style>
.cifras-intl{background:#FFFFFF;border:1px solid #E2DCCB;border-radius:12px;padding:22px 24px 18px;margin:0 0 26px;}
.cifras-intl .intl-tit{font-family:Georgia,serif;font-size:24px;margin:0 0 6px;padding-bottom:8px;border-bottom:2px solid #2E6B3E;}
.cifras-intl .intl-sub{font-size:15px;line-height:1.6;color:#3E4A42;margin:0 0 18px;max-width:660px;}
.cifras-intl .intl-grid{display:grid;grid-template-columns:1fr 1fr;gap:26px 34px;}
.cifras-intl .intl-panel h3{font-family:Georgia,serif;font-size:16px;margin:0 0 10px;color:#14231A;}
.cifras-intl .intl-fila{display:grid;grid-template-columns:118px 1fr 62px;align-items:center;gap:12px;padding:3px 0;}
.cifras-intl .intl-pais{display:flex;align-items:center;gap:7px;font-size:13px;color:#3E4A42;min-width:0;}
.cifras-intl .intl-nombre{white-space:nowrap;overflow:hidden;text-overflow:ellipsis;}
.cifras-intl .intl-flag{width:17px;height:12px;object-fit:cover;border-radius:2px;flex:none;box-shadow:0 0 0 1px rgba(0,0,0,.12);}
.cifras-intl .intl-sinflag{width:17px;height:12px;flex:none;}
.cifras-intl .intl-barra{background:#EFF3EA;border-radius:4px;height:14px;overflow:hidden;}
.cifras-intl .intl-barra i{display:block;height:100%;background:#A9BE93;border-radius:4px;}
.cifras-intl .intl-val{font-family:"Archivo",Arial,sans-serif;font-variant-numeric:tabular-nums;font-size:13px;text-align:right;color:#3E4A42;}
.cifras-intl .per .intl-pais{font-weight:700;color:#14231A;}
.cifras-intl .per .intl-barra i{background:#2E6B3E;}
.cifras-intl .per .intl-val{font-weight:700;color:#14231A;}
.cifras-intl .lac .intl-pais{font-style:italic;color:#7A6F55;}
.cifras-intl .lac .intl-barra i{background:#D8CDB0;}
.cifras-intl .intl-fuente{font-size:12px;color:#7A6F55;margin:16px 0 0;line-height:1.5;}
@media (max-width:760px){.cifras-intl .intl-grid{grid-template-columns:1fr;gap:20px;}}
</style>
"@

$salida = Join-Path $base "web\portada\datos\comparativo.html"
[IO.File]::WriteAllText($salida, ($css + "`n" + $html), (New-Object Text.UTF8Encoding($false)))
Write-Host ('comparativo generado: ' + (Get-Item $salida).Length + ' bytes')
