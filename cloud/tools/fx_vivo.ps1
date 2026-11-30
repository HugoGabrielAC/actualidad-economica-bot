# Refresco en vivo de la franja: deja un solo script (2 decimales) y limpia restos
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

$js = '<script id="ae-fx-vivo">(function(){function n(v,d){var s=v.toFixed(d).split(".");var e=s[0].replace(/\B(?=(\d{3})+(?!\d))/g,".");if(s[1]){e=e+","+s[1];}return e;}function pintar(id,txt){var el=document.getElementById(id);if(el){el.textContent=txt;}}function actualizar(){fetch("https://open.er-api.com/v6/latest/USD",{cache:"no-store"}).then(function(r){return r.json()}).then(function(j){if(!j){return;}if(!j.rates){return;}var pen=j.rates.PEN;if(!pen){return;}pintar("ae-dolar","S/ "+n(pen,2));if(j.rates.EUR){pintar("ae-euro","S/ "+n(pen/j.rates.EUR,2));}if(j.rates.BRL){pintar("ae-brl","S/ "+n(pen/j.rates.BRL,2));}if(j.rates.CNY){pintar("ae-cny","S/ "+n(pen/j.rates.CNY,2));}if(j.rates.CLP){pintar("ae-clp","S/ "+n(1000*pen/j.rates.CLP,2));}}).catch(function(){})}actualizar();setInterval(actualizar,600000);})();</script>'

$p = Invoke-RestMethod -Uri ("https://" + $domain + "/wp-json/wp/v2/pages/472?context=edit") -Headers $headers -TimeoutSec 60
$c = [string]$p.content.raw

# 1) quitar todos los scripts de tipo de cambio (cualquier version, cualquier envoltorio)
$quitados = 0
while ($true) {
  $m = [regex]::Match($c, '<script[^>]*>(?:(?!</script>)[\s\S])*?ae-dolar(?:(?!</script>)[\s\S])*?</script>')
  if (-not $m.Success) { break }
  $c = $c.Remove($m.Index, $m.Length)
  $quitados++
}
# limpiar comentarios de bloque vacios que hayan quedado
$c = [regex]::Replace($c, '<!-- wp:html -->\s*<!-- /wp:html -->', '')
$c = [regex]::Replace($c, '<!-- wp:html -->\s*</?p>\s*<!-- /wp:html -->', '')

# 2) quitar la flecha suelta que quedo como parrafo
$antes = $c.Length
$c = [regex]::Replace($c, '<p>\s*->\s*</p>', '')
$c = [regex]::Replace($c, '(?m)^\s*->\s*$[\r\n]*', '')
$flechas = $(if ($c.Length -lt $antes) { 'flecha suelta eliminada' } else { 'sin flecha suelta' })

# 3) instalar un unico script, antes del pie
$bloque = '<!-- wp:html -->' + $js + '<!-- /wp:html -->' + "`n"
$i = $c.IndexOf('<div class="wp-block-group alignfull ae-pie')
if ($i -lt 0) { $i = $c.IndexOf('<!-- wp:html --><div class="wp-block-group alignfull ae-pie') }
if ($i -ge 0) { $c = $c.Substring(0, $i) + $bloque + $c.Substring($i) } else { $c = $c + $bloque }

$json = @{ content = $c } | ConvertTo-Json -Depth 5 -Compress
Invoke-RestMethod -Uri ("https://" + $domain + "/wp-json/wp/v2/pages/472") -Method Post -Headers $headers -Body ([Text.Encoding]::UTF8.GetBytes($json)) -TimeoutSec 90 | Out-Null
Write-Host ('scripts quitados: ' + $quitados + ' | ' + $flechas + ' | un script instalado')
