# Crea la pagina Podcast con el ultimo video y la lista de episodios
$ErrorActionPreference = "Stop"
$base = Split-Path -Parent $PSScriptRoot
$domain = $env:WP_DOMAIN
if (-not $domain) { $domain = ([IO.File]::ReadAllText((Join-Path $base "tools\domain.txt"))).Trim() }
$usuario = "hugogabrielac"
if (Test-Path (Join-Path $base ".secrets\wordpress_usuario.txt")) {
  $u = ([IO.File]::ReadAllText((Join-Path $base ".secrets\wordpress_usuario.txt"))).Trim()
  if ($u) { $usuario = $u }
}
$pass = $env:WP_APP_PASSWORD
if (-not $pass) { $pass = ([IO.File]::ReadAllText((Join-Path $base ".secrets\wordpress_app_password.txt"))).Trim() }
$basico = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("$usuario`:$pass"))
$headers = @{ "Authorization" = "Basic $basico"; "Content-Type" = "application/json; charset=utf-8"; "User-Agent" = "Actualidad Economica (h----------.com)" }
$ua = @{ "User-Agent" = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) Chrome/131.0" }
$meses = @("ene","feb","mar","abr","may","jun","jul","ago","sep","oct","nov","dic")
$ac = [string][char]0x00E1; $ic = [string][char]0x00ED; $oc = [string][char]0x00F3

try {
  $rss = (Invoke-WebRequest -Uri "https://www.youtube.com/feeds/videos.xml?channel_id=UC__797T08iUoP9xHyh3c7bQ" -Headers $ua -TimeoutSec 60).Content
} catch { Write-Host ('sin feed: ' + $_.Exception.Message); exit 1 }

$eps = @()
foreach ($e in [regex]::Matches($rss, '<entry>([\s\S]*?)</entry>')) {
  $b = $e.Groups[1].Value
  $id = [regex]::Match($b, '<yt:videoId>([^<]+)<').Groups[1].Value
  $t = [System.Net.WebUtility]::HtmlDecode([regex]::Match($b, '<media:title>([^<]+)<').Groups[1].Value)
  $p = [regex]::Match($b, '<published>([^<]+)<').Groups[1].Value
  if (-not $id) { continue }
  $dt = [datetime]::Parse($p)
  $eps += ,@{ id = $id; titulo = $t; fecha = ($dt.Day.ToString() + ' ' + $meses[$dt.Month - 1] + ' ' + $dt.Year); dur = '' }
  if ($eps.Count -ge 6) { break }
}
if ($eps.Count -eq 0) { Write-Host 'sin episodios'; exit 1 }

# duracion del destacado
try {
  $h = (Invoke-WebRequest -Uri ("https://www.youtube.com/watch?v=" + $eps[0].id) -Headers $ua -TimeoutSec 60).Content
  $m = [regex]::Match($h, '"lengthSeconds":"(\d+)"')
  if ($m.Success) { $s = [int]$m.Groups[1].Value; $eps[0].dur = ([math]::Floor($s / 60)).ToString() + ':' + ($s % 60).ToString('00') }
} catch { }

$e0 = $eps[0]
# mapa de videos con pagina de transcripcion
$mapaPag = @{}
try {
  $rutaMapa = Join-Path $base 'web\portada\datos\podcast_paginas.json'
  if (Test-Path $rutaMapa) {
    $mj = Get-Content $rutaMapa -Raw -Encoding UTF8 | ConvertFrom-Json
    foreach ($prop in $mj.PSObject.Properties) { $mapaPag[$prop.Name] = [string]$prop.Value }
  }
} catch { }
function UrlEp([string]$id) {
  if ($mapaPag.ContainsKey($id)) { return 'https://hugogabrielamarillo.com/podcast/' + $mapaPag[$id] + '/' }
  return 'https://www.youtube.com/watch?v=' + $id
}

$lista = ''
for ($k = 1; $k -lt $eps.Count; $k++) {
  $e = $eps[$k]
  $destino = UrlEp $e.id
  $extra = ''
  if ($mapaPag.ContainsKey($e.id)) { $extra = ' <span class="ep-tag">transcripci' + $oc + 'n</span>' }
  $lista += '<div class="ep"><div class="mini"><img src="https://i.ytimg.com/vi/' + $e.id + '/mqdefault.jpg" alt=""></div><div><p class="f">' + $e.fecha + '</p><h3><a href="' + $destino + '">' + [System.Net.WebUtility]::HtmlEncode($e.titulo) + '</a>' + $extra + '</h3></div></div>' + "`n"
}

$btnTransc = ''
if ($mapaPag.ContainsKey($e0.id)) { $btnTransc = '<a class="pod-btn pod-borde" href="' + (UrlEp $e0.id) + '">Leer la transcripci' + $oc + 'n</a>' }

$html = '<div class="pod-intro"><p>Los episodios del canal, con su t' + $ic + 'tulo y su fecha. Cada video enlaza al an' + $ac + 'lisis escrito cuando existe, para leer lo que se dijo o volver al punto exacto.</p></div>' +
'<div class="pod-destacado"><div class="pod-video"><img src="https://i.ytimg.com/vi/' + $e0.id + '/maxresdefault.jpg" alt=""><div class="pod-play"><span>' + [char]0x25B6 + '</span></div>' + $(if ($e0.dur) { '<div class="pod-dur">' + $e0.dur + '</div>' } else { '' }) + '</div>' +
'<div class="pod-info"><p class="pod-meta">' + [char]0x00DA + 'ltimo episodio - ' + $e0.fecha + '</p><h2 class="pod-titulo">' + [System.Net.WebUtility]::HtmlEncode($e0.titulo) + '</h2>' +
'<p class="pod-desc">Un episodio nuevo cada d' + $ic + 'a. El an' + $ac + 'lisis completo, con las cifras y las fuentes, est' + $ac + ' en la secci' + $oc + 'n de an' + $ac + 'lisis.</p>' +
'<div class="pod-botones"><a class="pod-btn pod-verde" href="https://www.youtube.com/watch?v=' + $e0.id + '" target="_blank" rel="noopener">Ver en YouTube ' + [char]0x2192 + '</a>' + $btnTransc + '<a class="pod-btn pod-borde" href="https://hugogabrielamarillo.com/analisis-economico/">Ver todos los an' + $ac + 'lisis</a></div></div></div>' +
'<div class="pod-seccion"><h2>Episodios anteriores</h2><div class="pod-lista">' + $lista + '</div></div>'

$css = '.pod-intro{font-size:17px;line-height:1.7;color:#2A352E;margin:0 0 22px;max-width:820px;}' + "`n" +
'.pod-destacado{background:#FFFFFF;border:1px solid #E2DCCB;border-radius:12px;overflow:hidden;margin:0 0 28px;}' + "`n" +
'.pod-video{position:relative;background:#0B0B0B;line-height:0;}' + "`n" +
'.pod-video img{width:100%;display:block;aspect-ratio:16/9;object-fit:cover;}' + "`n" +
'.pod-play{position:absolute;inset:0;display:flex;align-items:center;justify-content:center;}' + "`n" +
'.pod-play span{width:68px;height:68px;border-radius:50%;background:rgba(255,255,255,.92);color:#111;display:flex;align-items:center;justify-content:center;font-size:24px;padding-left:4px;}' + "`n" +
'.pod-dur{position:absolute;right:14px;bottom:14px;background:rgba(0,0,0,.82);color:#fff;font-size:13px;font-weight:700;padding:3px 8px;border-radius:4px;line-height:1.2;}' + "`n" +
'.pod-info{padding:20px 24px 22px;}' + "`n" +
'.pod-meta{font-size:12px;letter-spacing:.08em;text-transform:uppercase;color:#7A6F55;margin:0 0 8px;}' + "`n" +
'.pod-titulo{font-family:Georgia,serif;font-size:28px;line-height:1.25;margin:0 0 10px;}' + "`n" +
'.pod-desc{font-size:16px;line-height:1.6;color:#2A352E;margin:0 0 14px;}' + "`n" +
'.pod-botones{display:flex;gap:10px;flex-wrap:wrap;}' + "`n" +
'.pod-btn{display:inline-block;font-size:14px;font-weight:600;padding:9px 16px;border-radius:8px;text-decoration:none;}' + "`n" +
'.pod-verde{background:#66C96D;color:#0B2E12;}' + "`n" +
'.pod-borde{border:1px solid #C9D3C4;color:#2E6B3E;}' + "`n" +
'.pod-seccion h2{font-family:Georgia,serif;font-size:26px;margin:0 0 14px;padding-bottom:8px;border-bottom:2px solid #2E6B3E;display:flex;align-items:center;gap:10px;}' + "`n" +
'.pod-seccion h2::before{content:"";width:6px;height:22px;background:#2E6B3E;border-radius:2px;}' + "`n" +
'.pod-lista{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:16px;}' + "`n" +
'.ep{display:grid;grid-template-columns:140px 1fr;gap:14px;background:#FFFFFF;border:1px solid #E6E0D0;border-radius:10px;padding:12px;align-items:start;}' + "`n" +
'.ep .mini img{width:100%;aspect-ratio:16/9;object-fit:cover;border-radius:6px;display:block;}' + "`n" +
'.ep .f{font-size:11px;letter-spacing:.06em;text-transform:uppercase;color:#7A6F55;margin:0 0 4px;}' + "`n" +
'.ep h3{font-family:Georgia,serif;font-size:16px;line-height:1.3;margin:0;}' + "`n" +
'.ep a{color:#14231A;text-decoration:none;}' + "`n" +
'@media (max-width:900px){.pod-lista{grid-template-columns:1fr;}.pod-titulo{font-size:22px;}}' + "`n"

$contenido = '<style>' + $css + '</style>' + $html

$busq = Invoke-RestMethod -Uri ("https://" + $domain + "/wp-json/wp/v2/pages?slug=podcast") -Headers $headers -TimeoutSec 60
$cuerpo = @{
  title = 'Podcast'
  slug = 'podcast'
  content = $contenido
  excerpt = 'Episodios del canal de YouTube: an' + $ac + 'lisis de econom' + $ic + 'a, defensa y comercio internacional, con enlace al an' + $ac + 'lisis escrito de cada tema.'
  status = 'publish'
}
$json = $cuerpo | ConvertTo-Json -Depth 5 -Compress
if (@($busq).Count -gt 0) {
  $resp = Invoke-RestMethod -Uri ("https://" + $domain + "/wp-json/wp/v2/pages/" + $busq[0].id) -Method Post -Headers $headers -Body ([Text.Encoding]::UTF8.GetBytes($json)) -TimeoutSec 90
  Write-Host ('pagina actualizada: ' + $resp.link + ' (id ' + $resp.id + ')')
} else {
  $resp = Invoke-RestMethod -Uri ("https://" + $domain + "/wp-json/wp/v2/pages") -Method Post -Headers $headers -Body ([Text.Encoding]::UTF8.GetBytes($json)) -TimeoutSec 90
  Write-Host ('pagina creada: ' + $resp.link + ' (id ' + $resp.id + ')')
}
