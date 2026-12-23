# Comparativo internacional: Peru frente a America Latina
# Fuentes: Banco Mundial (WDI), FMI (Monitor Fiscal) y J.P. Morgan (EMBI)
# Salidas:
#   web/portada/datos/comparativo.html  -> seis cuadros para la portada
#   web/portada/datos/comparativo_completo.html -> los 19 para la pagina Peru en cifras
$ErrorActionPreference = "Stop"
$base = Split-Path -Parent $PSScriptRoot
$cultura = [System.Globalization.CultureInfo]::GetCultureInfo("es-ES")
$inv = [System.Globalization.CultureInfo]::InvariantCulture

$acU = [char]0x00FA
$acE = [char]0x00E9
$acI = [char]0x00ED
$acO = [char]0x00F3
$acA = [char]0x00E1
$acN = [char]0x00F1

$paises = @(
  @{ c = 'PER'; n = ('Per' + $acU); b = 'pe' },
  @{ c = 'CHL'; n = 'Chile'; b = 'cl' },
  @{ c = 'COL'; n = 'Colombia'; b = 'co' },
  @{ c = 'MEX'; n = ('M' + $acE + 'xico'); b = 'mx' },
  @{ c = 'BRA'; n = 'Brasil'; b = 'br' },
  @{ c = 'ARG'; n = 'Argentina'; b = 'ar' }
)
$codigos = ($paises | ForEach-Object { $_.c }) -join ';'
$cache = @{}
$notas = @()
$actualizado = '2026'

function Bajar([string]$indicador, [string]$grupo) {
  if ($cache.ContainsKey($indicador)) { return $cache[$indicador] }
  $url = 'https://api.worldbank.org/v2/country/' + $grupo + '/indicator/' + $indicador + '?format=json&per_page=400&date=2015:2026'
  $intentos = 0
  while ($intentos -lt 3) {
    try {
      $r = Invoke-RestMethod -Uri $url -Headers @{ 'User-Agent' = 'Actualidad Economica (hugogabrielamarillo.com)' } -TimeoutSec 90
      $cache[$indicador] = $r
      if ($r -and $r.Count -ge 2 -and $actualizado -eq '2026' -and $r[0].lastupdated) {
        try {
          $d = [datetime]::Parse([string]$r[0].lastupdated)
          $meses = @('enero','febrero','marzo','abril','mayo','junio','julio','agosto','setiembre','octubre','noviembre','diciembre')
          $script:actualizado = $meses[$d.Month - 1] + ' de ' + $d.Year
        } catch { }
      }
      return $r
    } catch {
      $intentos++
      if ($intentos -ge 3) { return $null }
      Start-Sleep -Seconds 2
    }
  }
  return $null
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

function Render([string]$titulo, [string]$etiqueta, $items, [string]$sufijo, [int]$dec, [string]$prefijo, [string]$nota) {
  if (-not $items -or $items.Count -eq 0) { return '' }
  $max = 0.0
  foreach ($f in $items) { if ($null -ne $f.v -and [Math]::Abs($f.v) -gt $max) { $max = [Math]::Abs($f.v) } }
  if ($max -le 0) { return '' }
  $ordenado = $items | Sort-Object @{ Expression = { if ($null -eq $_.v) { -999 } else { $_.v } }; Descending = $true }
  $h = '<div class="intl-panel"><h3>' + $titulo + '</h3>'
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

function FilasSerie($json, [double]$factor, [bool]$conLcn) {
  $filas = @()
  foreach ($p in $paises) {
    $s = Datos $json $p.c
    if ($factor -ne 1.0) {
      $o = @{}
      foreach ($k in $s.Keys) { $o[$k] = $s[$k] * $factor }
      $s = $o
    }
    $filas += @{ n = $p.n; b = $p.b; per = ($p.c -eq 'PER'); lac = $false; serie = $s }
  }
  if ($conLcn) {
    $s = Datos $json 'LCN'
    if ($factor -ne 1.0) { $o = @{}; foreach ($k in $s.Keys) { $o[$k] = $s[$k] * $factor }; $s = $o }
    $filas += @{ n = ('Am' + $acE + 'rica Latina'); b = ''; per = $false; lac = $true; serie = $s }
  }
  return $filas
}

function AnioComun($filas) {
  $anios = @{}
  foreach ($f in $filas) {
    foreach ($k in $f.serie.Keys) {
      $a = [int]$k
      if (-not $anios.ContainsKey($a)) { $anios[$a] = 0 }
      $anios[$a] = $anios[$a] + 1
    }
  }
  $per = $null
  foreach ($f in $filas) { if ($f.per) { $per = $f.serie } }
  $mejor = 0
  foreach ($a in ($anios.Keys | Sort-Object -Descending)) {
    if ($anios[$a] -lt 4) { continue }
    if ($per -and -not $per.ContainsKey([string]$a)) { continue }
    $mejor = $a
    break
  }
  return $mejor
}

function PanelFilas([string]$titulo, $filas, [string]$sufijo, [int]$dec, [string]$prefijo) {
  $anio = AnioComun $filas
  if ($anio -eq 0) { return '' }
  $items = @()
  foreach ($f in $filas) {
    $v = $null
    if ($f.serie.ContainsKey([string]$anio)) { $v = $f.serie[[string]$anio] }
    $items += @{ n = $f.n; b = $f.b; v = $v; per = $f.per; lac = $f.lac }
  }
  return (Render $titulo ([string]$anio) $items $sufijo $dec $prefijo '')
}

function PanelWb([string]$titulo, [string]$indicador, [string]$sufijo, [int]$dec, [string]$prefijo, [double]$factor, [bool]$conLcn) {
  $json = Bajar $indicador ($codigos + $(if ($conLcn) { ';LCN' } else { '' }))
  if (-not $json) { return '' }
  $filas = FilasSerie $json $factor $conLcn
  return (PanelFilas $titulo $filas $sufijo $dec $prefijo)
}

function PanelReservasPib() {
  $jr = Bajar 'FI.RES.TOTL.CD' $codigos
  $jg = Bajar 'NY.GDP.MKTP.CD' $codigos
  if (-not $jr -or -not $jg) { return '' }
  $filas = @()
  foreach ($p in $paises) {
    $sr = Datos $jr $p.c; $sg = Datos $jg $p.c
    $h = @{}
    foreach ($k in $sr.Keys) { if ($sg.ContainsKey($k) -and $sg[$k] -gt 0) { $h[$k] = $sr[$k] / $sg[$k] * 100.0 } }
    $filas += @{ n = $p.n; b = $p.b; per = ($p.c -eq 'PER'); lac = $false; serie = $h }
  }
  return (PanelFilas 'Reservas sobre el PIB' $filas '%' 1 '')
}

function PanelJson([string]$titulo, [string]$ruta, [string]$sufijo, [int]$dec, [string]$prefijo) {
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
  return (Render $titulo $etiqueta $items $sufijo $dec $prefijo $nota)
}

function Grupo([string]$titulo) {
  return '<div class="intl-grupo">' + $titulo + '</div>'
}

# ---------------------------------------------------------------- cuadros
$pctPbi = '% del PBI'
$pInflacion = PanelWb ('Inflaci' + $acO + 'n anual') 'FP.CPI.TOTL.ZG' '%' 1 '' 1.0 $true
$pPib = PanelWb 'Crecimiento del PIB' 'NY.GDP.MKTP.KD.ZG' '%' 1 '' 1.0 $true
$pCuenta = PanelWb 'Cuenta corriente' 'BN.CAB.XOKA.GD.ZS' $pctPbi 1 '' 1.0 $true
$pBalanza = PanelWb 'Balanza comercial' 'NE.RSB.GNFS.ZS' $pctPbi 1 '' 1.0 $false
$pReservas = PanelWb 'Reservas internacionales' 'FI.RES.TOTL.CD' 'mil M' 1 'US$ ' 0.000000001 $false
$pReservasPib = PanelReservasPib
$pMeses = PanelWb ('Reservas en meses de importaci' + $acO + 'n') 'FI.RES.TOTL.MO' 'meses' 1 '' 1.0 $false
$pExport = PanelWb 'Exportaciones de bienes' 'TX.VAL.MRCH.CD.WT' 'mil M' 1 'US$ ' 0.000000001 $false
$pIed = PanelWb ('Inversi' + $acO + 'n extranjera directa') 'BX.KLT.DINV.WD.GD.ZS' $pctPbi 1 '' 1.0 $false
$pRiesgo = PanelJson ('Riesgo pa' + $acI + 's (EMBI)') (Join-Path $base 'web\portada\datos\riesgo_pais.json') 'pb' 0 ''
$pTurismo = PanelWb 'Llegadas de turistas' 'ST.INT.ARVL' 'millones' 1 '' 0.000001 $false
$pDeuda = PanelJson ('Deuda p' + $acU + 'blica') (Join-Path $base 'web\portada\datos\deuda_comparada.json') '%' 1 ''
$pTribut = PanelWb ('Presi' + $acO + 'n tributaria') 'GC.TAX.TOTL.GD.ZS' $pctPbi 1 '' 1.0 $false
$pSalud = PanelWb 'Gasto en salud' 'SH.XPD.CHEX.GD.ZS' $pctPbi 1 '' 1.0 $false
$pEduc = PanelWb ('Gasto en educaci' + $acO + 'n') 'SE.XPD.TOTL.GD.ZS' $pctPbi 1 '' 1.0 $false
$pPobreza = PanelWb ('Pobreza monetaria') 'SI.POV.NAHC' '%' 1 '' 1.0 $false
$pGini = PanelWb ('Desigualdad (Gini)') 'SI.POV.GINI' 'puntos' 1 '' 1.0 $false
$pCo2 = PanelWb ('Emisiones de CO' + [char]0x2082 + ' por habitante') 'EN.GHG.CO2.PC.CE.AR5' 't' 1 '' 1.0 $false
$pRenov = PanelWb ('Energ' + $acI + 'a renovable (% del consumo final)') 'EG.FEC.RNEW.ZS' '%' 1 '' 1.0 $false

$notas += ('Pobreza monetaria: cada pa' + $acI + 's aplica su propia l' + $acI + 'nea nacional, as' + $acI + ' que el orden es orientativo y no estrictamente comparable.')
$notas += ('Energ' + $acI + 'a renovable: participaci' + $acO + 'n en el consumo final de energ' + $acI + 'a; el ' + $acU + 'ltimo dato comparable es de 2021.')
$notas += ('Turismo: llegadas internacionales; el ' + $acU + 'ltimo a' + $acN + 'o completo y comparable es 2019, antes de la pandemia.')

$fuentes = '<p class="intl-fuente">Fuentes: Banco Mundial, Indicadores del Desarrollo Mundial (actualizaci' + $acO + 'n de ' + $actualizado + '), para todos los indicadores salvo los dos que se detallan; FMI, Monitor Fiscal de octubre de 2025, para deuda p' + $acU + 'blica; J.P. Morgan, EMBI Global Diversified difundido por el Banco Central de la Rep' + $acU + 'blica Dominicana, para riesgo pa' + $acI + 's. Cada cuadro indica el a' + $acN + 'o del dato: algunos indicadores se publican con dos o tres a' + $acN + 'os de retraso, por eso conviene leer la fecha antes que la barra.</p>' + "`n" +
  $(if ($notas.Count -gt 0) { '<p class="intl-fuente">Precisiones: ' + ($notas -join ' ') + '</p>' + "`n" } else { '' })

$titulo = 'C' + $acO + 'mo est' + $acA + ' el Per' + $acU + ' frente a la regi' + $acO + 'n'

# fecha de actualizacion, en espanol
$mesesEs = @('enero','febrero','marzo','abril','mayo','junio','julio','agosto','setiembre','octubre','noviembre','diciembre')
$hoy = Get-Date
$fechaHoy = [string]$hoy.Day + ' de ' + $mesesEs[$hoy.Month - 1] + ' de ' + [string]$hoy.Year
$cabecera = '<div class="intl-cab"><h2 class="intl-tit">' + $titulo + '</h2><span class="intl-fecha">' + $fechaHoy + '</span></div>' + "`n"

# --- version de la portada: seis cuadros y enlace a la pagina completa ---
$htmlPortada = '<div class="cifras-intl" id="datos-peru">' + "`n" +
  $cabecera +
  '<p class="intl-sub">' + ('Seis cuadros para ubicar la econom' + $acI + 'a peruana de un vistazo. El tablero completo, con diecinueve indicadores, est' + $acA + ' en Per' + $acU + ' en cifras.') + '</p>' + "`n" +
  '<div class="intl-grid">' + "`n" + $pInflacion + $pPib + $pReservasPib + $pExport + $pDeuda + $pRiesgo + '</div>' + "`n" +
  '<a class="intl-boton" href="https://hugogabrielamarillo.com/peru-en-cifras/">Ver los 19 indicadores ' + [char]0x2192 + '</a>' + "`n" +
  '</div>'

# --- version completa: los 19, agrupados ---
$htmlCompleto = '<div class="cifras-intl">' + "`n" +
  $cabecera +
  '<p class="intl-sub">' + ('Diecinueve indicadores para ubicar la econom' + $acI + 'a peruana en Am' + $acE + 'rica Latina, agrupados por tema. Los pa' + $acI + 'ses se ordenan de mayor a menor y el Per' + $acU + ' va resaltado.') + '</p>' + "`n" +
  '<div class="intl-grid">' + "`n" +
  (Grupo 'Precios y actividad') + $pInflacion + $pPib + $pCuenta + $pBalanza +
  (Grupo 'Sector externo') + $pReservas + $pReservasPib + $pMeses + $pExport + $pIed + $pRiesgo + $pTurismo +
  (Grupo 'Fisco') + $pDeuda + $pTribut + $pSalud + $pEduc +
  (Grupo 'Social y ambiente') + $pPobreza + $pGini + $pCo2 + $pRenov +
  '</div>' + "`n" + $fuentes +
  '</div>'

$css = @"
<style>
.cifras-intl{background:#FFFFFF;border:1px solid #E2DCCB;border-radius:12px;padding:22px 24px 18px;margin:0 0 26px;}
.cifras-intl .intl-cab{display:flex;align-items:baseline;justify-content:space-between;gap:18px;flex-wrap:wrap;border-bottom:2px solid #2E6B3E;padding:0 0 8px;margin:0 0 12px;}
.cifras-intl .intl-tit{font-family:Georgia,serif;font-size:24px;margin:0;border-bottom:0;padding:0;}
.cifras-intl .intl-fecha{font-family:"Archivo",Arial,sans-serif;font-size:13px;color:#7A6F55;white-space:nowrap;}
.cifras-intl .intl-sub{font-size:15px;line-height:1.6;color:#3E4A42;margin:0 0 18px;max-width:660px;}
.cifras-intl .intl-grid{display:grid;grid-template-columns:1fr 1fr;gap:26px 34px;}
.cifras-intl .intl-grupo{grid-column:1/-1;font-family:Georgia,serif;font-size:13px;letter-spacing:.12em;text-transform:uppercase;color:#7A6F55;font-weight:700;border-bottom:1px solid #E2DCCB;padding:10px 0 6px;margin:2px 0 -6px;}
.cifras-intl .intl-panel h3{font-family:Georgia,serif;font-size:16px;margin:0 0 10px;color:#14231A;}
.cifras-intl .intl-fila{display:grid;grid-template-columns:112px 1fr 78px;align-items:center;gap:10px;padding:3px 0;}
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
.cifras-intl .intl-fuente{font-size:12px;color:#7A6F55;margin:16px 0 0;line-height:1.5;}
.cifras-intl .intl-boton{display:block;width:max-content;margin:20px auto 0;font-family:"Archivo",Arial,sans-serif;font-size:14px;font-weight:600;color:#2E6B3E;text-decoration:none;border:1px solid #66C96D;border-radius:8px;padding:9px 20px;}
.cifras-intl .intl-boton:hover{background:#66C96D;color:#FFFFFF;}
@media (max-width:760px){.cifras-intl .intl-grid{grid-template-columns:1fr;gap:20px;}}
</style>
"@

$salida1 = Join-Path $base "web\portada\datos\comparativo.html"
$salida2 = Join-Path $base "web\portada\datos\comparativo_completo.html"
[IO.File]::WriteAllText($salida1, ($css + "`n" + $htmlPortada), (New-Object Text.UTF8Encoding($false)))
[IO.File]::WriteAllText($salida2, ($css + "`n" + $htmlCompleto), (New-Object Text.UTF8Encoding($false)))
Write-Host ('comparativo portada: ' + (Get-Item $salida1).Length + ' bytes | completo: ' + (Get-Item $salida2).Length + ' bytes')
