# Genera el mapa interactivo de pobreza por departamento (INEI, ENAHO 2024)
# Salida: web/portada/datos/mapa_pobreza.html  (fragmento para la pagina Peru en cifras)
$ErrorActionPreference = "Stop"
$base = "D:\OpenCode_Gabriel"
$cultura = [System.Globalization.CultureInfo]::GetCultureInfo("es-ES")
$inv = [System.Globalization.CultureInfo]::InvariantCulture

$cI = [char]0x00ED   # i acentuada
$cA = [char]0x00E1   # a acentuada
$cO = [char]0x00F3   # o acentuada
$U = [char]0x00FA   # u acentuada
$cN = [char]0x00F1   # enie
$cMENOS = [char]0x2212
$cGUION = [char]0x2013

# ---------------------------------------------------------------- datos (INEI, Cuadro III.1)
# v = incidencia 2024 (%), d = variacion en puntos porcentuales frente a 2023
$datos = @{
  'AMAZONAS'      = @{ v = 25.7; d = -0.1; n = 'Amazonas' }
  'ANCASH'        = @{ v = 22.8; d = -2.2; n = ('_' + 'n' + 'cash').Replace('_', [string][char]0x00C1) }
  'APURIMAC'      = @{ v = 24.0; d = -1.8; n = ('Apur' + $cI + 'mac') }
  'AREQUIPA'      = @{ v = 15.8; d = 1.9;  n = 'Arequipa' }
  'AYACUCHO'      = @{ v = 32.8; d = -6.6; n = 'Ayacucho' }
  'CAJAMARCA'     = @{ v = 45.0; d = 0.5;  n = 'Cajamarca' }
  'CALLAO'        = @{ v = 33.9; d = -0.3; n = 'Callao' }
  'CUSCO'         = @{ v = 18.5; d = -3.2; n = 'Cusco' }
  'HUANCAVELICA'  = @{ v = 33.4; d = -6.1; n = 'Huancavelica' }
  'HUANUCO'       = @{ v = 39.0; d = -0.2; n = ('Hu' + $cA + 'nuco') }
  'ICA'           = @{ v = 6.0;  d = -0.9; n = 'Ica' }
  'JUNIN'         = @{ v = 18.5; d = -5.8; n = ('Jun' + $cI + 'n') }
  'LA LIBERTAD'   = @{ v = 30.2; d = -1.4; n = 'La Libertad' }
  'LAMBAYEQUE'    = @{ v = 14.0; d = -3.9; n = 'Lambayeque' }
  'LIMA'          = @{ v = 21.7; d = -4.4; n = 'Lima' }
  'LORETO'        = @{ v = 43.0; d = -0.5; n = 'Loreto' }
  'MADRE DE DIOS' = @{ v = 11.1; d = -5.5; n = 'Madre de Dios' }
  'MOQUEGUA'      = @{ v = 11.0; d = -2.1; n = 'Moquegua' }
  'PASCO'         = @{ v = 39.0; d = -2.7; n = 'Pasco' }
  'PIURA'         = @{ v = 31.9; d = -1.2; n = 'Piura' }
  'PUNO'          = @{ v = 39.9; d = -1.7; n = 'Puno' }
  'SAN MARTIN'    = @{ v = 22.0; d = -0.6; n = ('San Mart' + $cI + 'n') }
  'TACNA'         = @{ v = 24.0; d = -2.7; n = 'Tacna' }
  'TUMBES'        = @{ v = 26.9; d = -2.1; n = 'Tumbes' }
  'UCAYALI'       = @{ v = 27.1; d = 0.2;  n = 'Ucayali' }
}

function Clase([double]$v) {
  if ($v -lt 10) { return 1 }
  if ($v -lt 20) { return 2 }
  if ($v -lt 30) { return 3 }
  if ($v -lt 40) { return 4 }
  return 5
}

# ---------------------------------------------------------------- geometria
$geo = [IO.File]::ReadAllText((Join-Path $base "web\portada\datos\peru_departamentos.geojson"), [Text.Encoding]::UTF8) | ConvertFrom-Json

$fichas = New-Object System.Collections.ArrayList
foreach ($f in $geo.features) {
  $anillos = New-Object System.Collections.ArrayList
  if ($f.geometry.type -eq 'Polygon') {
    foreach ($anillo in $f.geometry.coordinates) { [void]$anillos.Add($anillo) }
  } else {
    foreach ($poli in $f.geometry.coordinates) { foreach ($anillo in $poli) { [void]$anillos.Add($anillo) } }
  }
  [void]$fichas.Add(@{ k = [string]$f.properties.NOMBDEP; anillos = $anillos })
}

$minLon = 999.0; $maxLon = -999.0; $minLat = 99.0; $maxLat = -99.0
foreach ($f in $fichas) {
  foreach ($anillo in $f.anillos) {
    foreach ($p in $anillo) {
      $lon = [double]$p[0]; $lat = [double]$p[1]
      if ($lon -lt $minLon) { $minLon = $lon }
      if ($lon -gt $maxLon) { $maxLon = $lon }
      if ($lat -lt $minLat) { $minLat = $lat }
      if ($lat -gt $maxLat) { $maxLat = $lat }
    }
  }
}

$ancho = 400.0
$k = $ancho / ($maxLon - $minLon)
$alto = [Math]::Round(($maxLat - $minLat) * $k, 0)

$paths = New-Object Text.StringBuilder
foreach ($f in $fichas) {
  $clave = $f.k
  if (-not $datos.ContainsKey($clave)) { continue }
  $d = $datos[$clave]
  $cl = Clase $d.v
  $d0 = New-Object Text.StringBuilder
  foreach ($anillo in $f.anillos) {
    $primero = $true
    $lastX = 0.0; $lastY = 0.0
    foreach ($p in $anillo) {
      $x = ([double]$p[0] - $minLon) * $k
      $y = ($maxLat - [double]$p[1]) * $k
      if (-not $primero) {
        $dx = $x - $lastX; $dy = $y - $lastY
        if ([Math]::Sqrt($dx * $dx + $dy * $dy) -lt 0.9) { continue }
      }
      $xs = $x.ToString('0.0', $inv); $ys = $y.ToString('0.0', $inv)
      if ($primero) { [void]$d0.Append('M' + $xs + ' ' + $ys); $primero = $false }
      else { [void]$d0.Append('L' + $xs + ' ' + $ys) }
      $lastX = $x; $lastY = $y
    }
    [void]$d0.Append('Z')
  }
  $pct = $d.v.ToString('0.0', $cultura)
  $difTxt = $(if ($d.d -gt 0) { '+' } else { '' }) + $d.d.ToString('0.0', $cultura)
  $nomEnc = [System.Net.WebUtility]::HtmlEncode($d.n)
  [void]$paths.Append('<path class="m c' + $cl + '" tabindex="0" role="button" data-k="' + $clave + '" data-p="' + $pct + '" data-d="' + $difTxt + '" data-n="' + $nomEnc + '" d="' + $d0.ToString() + '"><title>' + $nomEnc + ': ' + $pct + ' %</title></path>' + "`n")
}

$orden = $datos.Keys | Sort-Object { - $datos[$_].v }
$rangoJs = '{'
$i = 1
foreach ($kk in $orden) { $rangoJs += '"' + $kk + '":' + $i + ','; $i++ }
$rangoJs = $rangoJs.TrimEnd(',') + '}'

$js = @'
(function(){
  var panel = document.getElementById('ae-mapa-panel');
  if (!panel) { return; }
  var mapa = document.getElementById('ae-mapa-svg');
  if (!mapa) { return; }
  var nom = panel.querySelector('.m-nom'), val = panel.querySelector('.m-val');
  var dif = panel.querySelector('.m-dif'), rank = panel.querySelector('.m-rank');
  var nota = panel.querySelector('.m-nota');
  var rangos = __RANGOS__;
  var total = 25;

  function pinta(n, v, d, r, extra, sube) {
    nom.textContent = n;
    val.textContent = v;
    dif.textContent = d;
    dif.className = 'm-dif ' + (sube ? 'sube' : 'baja');
    rank.textContent = r;
    nota.textContent = extra;
  }
  function base() {
    pinta('Perú', '27,6 %', '−1,4 pp frente a 2023', '25 departamentos y el Callao', 'Promedio nacional del año 2024.', false);
  }
  function mostrar(el) {
    var k = el.getAttribute('data-k');
    var n = el.getAttribute('data-n');
    var p = el.getAttribute('data-p');
    var d = el.getAttribute('data-d');
    var r = rangos[k];
    var num = parseFloat(p.replace(',', '.'));
    var extra = num >= 27.6 ? 'Por encima del promedio nacional (27,6 %).' : 'Por debajo del promedio nacional (27,6 %).';
    if (k === 'LIMA') { extra = 'Lima provincias. Lima Metropolitana registró 27,6 %.'; }
    if (k === 'CALLAO') { extra = 'Provincia Constitucional del Callao, por encima del promedio nacional.'; }
    pinta(n, p + ' %', (d.indexOf('+') === 0 ? '+' + d.substring(1) : d.replace('-', '−')) + ' pp frente a 2023', 'Puesto ' + r + ' de ' + total, extra, d.indexOf('+') === 0);
    var prev = mapa.querySelector('.m.activo');
    if (prev) { prev.classList.remove('activo'); }
    el.classList.add('activo');
  }
  mapa.addEventListener('mouseover', function(e) {
    if (e.target && e.target.classList && e.target.classList.contains('m')) { mostrar(e.target); }
  });
  mapa.addEventListener('mouseleave', base);
  mapa.addEventListener('focusin', function(e) {
    if (e.target && e.target.classList && e.target.classList.contains('m')) { mostrar(e.target); }
  });
  mapa.addEventListener('focusout', base);
  mapa.addEventListener('click', function(e) {
    if (e.target && e.target.classList && e.target.classList.contains('m')) { mostrar(e.target); }
  });
})();
'@
$js = $js.Replace('__RANGOS__', $rangoJs)

$leyenda = ''
$etiquetas = @(('< 10 %'), '10' + $cGUION + '20 %', '20' + $cGUION + '30 %', '30' + $cGUION + '40 %', ('40 % o m' + $cA + 's'))
for ($j = 1; $j -le 5; $j++) {
  $leyenda += '<div class="m-lg"><span class="m-sq c' + $j + '"></span>' + $etiquetas[$j - 1] + '</div>'
}

$titulo = 'Pobreza monetaria por departamento'
$bajada = 'Porcentaje de la poblaci' + $cO + 'n por debajo de la l' + $cI + 'nea de pobreza en 2024. Pasa el cursor, toca un departamento o usa el tabulador para ver su dato.'

$html = @"
<div class="cifras-mapa">
  <h2 class="m-tit">$titulo</h2>
  <p class="m-sub">$bajada</p>
  <div class="m-flex">
    <div class="m-lienzo">
      <svg id="ae-mapa-svg" viewBox="0 0 $ancho $alto" role="img" aria-label="Mapa del Per&#250; con la pobreza monetaria por departamento en 2024">
$($paths.ToString())      </svg>
      <div class="m-leyenda">$leyenda</div>
    </div>
    <div class="m-panel" id="ae-mapa-panel">
      <div class="m-nom">Per&#250;</div>
      <div class="m-val">27,6 %</div>
      <div class="m-dif baja">${cMENOS}1,4 pp frente a 2023</div>
      <div class="m-rank">25 departamentos y el Callao</div>
      <p class="m-nota">Promedio nacional del a${cN}o 2024.</p>
    </div>
  </div>
  <p class="m-fuente">Fuente: INEI, Encuesta Nacional de Hogares, <em>Per&#250;: Evoluci${cO}n de la Pobreza Monetaria 2015${cGUION}2024</em> (cuadro III.1). El color indica el nivel de pobreza de cada departamento.</p>
</div>
<style>
.cifras-mapa{background:#FFFFFF;border:1px solid #E2DCCB;border-radius:12px;padding:22px 24px 18px;margin:0 0 26px;}
.cifras-mapa .m-tit{font-family:Georgia,serif;font-size:24px;margin:0 0 6px;padding-bottom:8px;border-bottom:2px solid #2E6B3E;}
.cifras-mapa .m-sub{font-size:15px;line-height:1.6;color:#3E4A42;margin:0 0 14px;max-width:640px;}
.cifras-mapa .m-flex{display:flex;gap:26px;align-items:center;flex-wrap:wrap;}
.cifras-mapa .m-lienzo{flex:1 1 300px;max-width:470px;}
.cifras-mapa svg{width:100%;height:auto;display:block;}
.cifras-mapa svg .m{stroke:#FFFFFF;stroke-width:1;cursor:pointer;transition:opacity .15s;outline:none;}
.cifras-mapa svg .m:hover,.cifras-mapa svg .m.activo{stroke:#14231A;stroke-width:1.6;}
.cifras-mapa .c1{fill:#DDEBD2;}.cifras-mapa .c2{fill:#C3D9A4;}.cifras-mapa .c3{fill:#E0C281;}.cifras-mapa .c4{fill:#C1793F;}.cifras-mapa .c5{fill:#8E2F1E;}
.cifras-mapa .m-leyenda{display:flex;flex-wrap:wrap;gap:6px 14px;margin:12px 0 0;font-size:12px;color:#3E4A42;}
.cifras-mapa .m-lg{display:flex;align-items:center;gap:6px;}
.cifras-mapa .m-sq{width:14px;height:14px;border-radius:3px;display:inline-block;}
.cifras-mapa .m-panel{flex:0 1 230px;background:#FBF9F2;border:1px solid #E2DCCB;border-radius:10px;padding:16px 18px;}
.cifras-mapa .m-nom{font-family:Georgia,serif;font-size:19px;font-weight:700;line-height:1.2;}
.cifras-mapa .m-val{font-family:"Archivo",Arial,sans-serif;font-variant-numeric:tabular-nums;font-size:38px;font-weight:700;line-height:1.1;margin:4px 0 2px;}
.cifras-mapa .m-dif{font-size:13px;font-weight:600;color:#5C675E;}
.cifras-mapa .m-dif.sube{color:#A8451F;}
.cifras-mapa .m-dif.baja{color:#2E6B3E;}
.cifras-mapa .m-rank{font-size:12px;color:#7A6F55;margin:8px 0 0;text-transform:uppercase;letter-spacing:.05em;}
.cifras-mapa .m-nota{font-size:13px;color:#3E4A42;line-height:1.5;margin:8px 0 0;}
.cifras-mapa .m-fuente{font-size:12px;color:#7A6F55;margin:14px 0 0;line-height:1.5;}
@media (max-width:640px){.cifras-mapa .m-flex{flex-direction:column;align-items:stretch;}.cifras-mapa .m-panel{flex:1 1 auto;}.cifras-mapa .m-lienzo{max-width:100%;}}
</style>
<script>
$js
</script>
"@

$salida = Join-Path $base "web\portada\datos\mapa_pobreza.html"
[IO.File]::WriteAllText($salida, $html, (New-Object Text.UTF8Encoding($false)))
Write-Host ('mapa generado: ' + (Get-Item $salida).Length + ' bytes | ' + $ancho + 'x' + $alto)
