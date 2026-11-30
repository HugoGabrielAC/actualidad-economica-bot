# Rehace la portada: datos regionales arriba, tres analisis, amenidades y videos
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

$p = Invoke-RestMethod -Uri ("https://" + $domain + "/wp-json/wp/v2/pages/472?context=edit") -Headers $headers -TimeoutSec 60
$c = [string]$p.content.raw
$orig = $c.Length

# 1) menu: Peru en cifras apunta al bloque de datos de la portada
$c = $c.Replace('<a href="https://hugogabrielamarillo.com/peru-en-cifras/">Perú en cifras</a>', '<a href="#datos-peru">Perú en cifras</a>')

# 2) marcadores para el bloque de datos, justo debajo de la franja de tipo de cambio
if (-not $c.Contains('ae-datos:inicio')) {
  $iStrip = $c.IndexOf('ae-fx-strip')
  if ($iStrip -gt 0) {
    $iFin = $c.IndexOf('</div><!-- /wp:html -->', $iStrip)
    if ($iFin -gt 0) {
      $pos = $iFin + '<div></div><!-- /wp:html -->'.Length - 10
      $pos = $c.IndexOf('<!-- /wp:html -->', $iStrip) + '<!-- /wp:html -->'.Length
      $c = $c.Substring(0, $pos) + "`n<!-- ae-datos:inicio --><!-- ae-datos:fin -->`n" + $c.Substring($pos)
      Write-Host 'marcadores insertados'
    }
  }
}

# 3) tres analisis destacados en lugar de la columna doble
$nuevo = @'
<div class="ae-destacado">
<h2 class="ae-titulo-seccion">Análisis destacado</h2>
<div class="ae-tres" id="ae-tres">
<article class="ae-post"><a href="https://hugogabrielamarillo.com/2026/11/24/callao-actualiza-plan-maestro-tras-llegada-chancay/"><img src="https://i0.wp.com/hugogabrielamarillo.com/wp-content/uploads/2026/11/vista-puerto-del-callao.jpg?ssl=1" alt="" decoding="async"></a><h3 class="ae-post-tit"><a href="https://hugogabrielamarillo.com/2026/11/24/callao-actualiza-plan-maestro-tras-llegada-chancay/">El Callao actualiza su plan tras la llegada de Chancay: ¿qué cambia para el comercio peruano?</a></h3><p class="ae-post-ex">El puerto replantea su plan maestro mientras Chancay empieza a operar. Qué se juega el comercio exterior peruano.</p></article>
<article class="ae-post"><a href="https://hugogabrielamarillo.com/2026/11/21/cuanto-arancel-paga-el-peru-en-estados-unidos/"><img src="https://i0.wp.com/hugogabrielamarillo.com/wp-content/uploads/2026/10/pexels-photo-210607.jpeg?ssl=1" alt="" decoding="async"></a><h3 class="ae-post-tit"><a href="https://hugogabrielamarillo.com/2026/11/21/cuanto-arancel-paga-el-peru-en-estados-unidos/">Cuánto arancel paga en realidad el Perú en Estados Unidos</a></h3><p class="ae-post-ex">La tarifa efectiva no es la del anuncio. Qué productos pagan más y cómo se compara con la región.</p></article>
<article class="ae-post"><a href="https://hugogabrielamarillo.com/2026/11/21/peru-eeuu-crece-relacion-comercial-o-solo-valor-cobre/"><img src="https://i0.wp.com/hugogabrielamarillo.com/wp-content/uploads/2026/10/pexels-photo-36049211.jpeg?ssl=1" alt="" decoding="async"></a><h3 class="ae-post-tit"><a href="https://hugogabrielamarillo.com/2026/11/21/peru-eeuu-crece-relacion-comercial-o-solo-valor-cobre/">Perú–EE. UU.: ¿crece la relación comercial o solo el valor del cobre?</a></h3><p class="ae-post-ex">El intercambio sube, pero la canasta se concentra. Qué mide realmente el auge.</p></article>
</div>
<div class="ae-ver-todos"><a href="https://hugogabrielamarillo.com/analisis-economico/">Ver todos los análisis →</a></div>
</div>
<style id="ae-portada-css">
.ae-destacado{background:#FFFFFF;border-radius:16px;padding:22px 24px 20px;margin:0 0 26px;box-shadow:0 1px 4px rgba(0,0,0,0.07);}
.ae-tres{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:26px;margin:16px 0 4px;}
.ae-post{display:flex;flex-direction:column;}
.ae-post img{width:100%;height:180px;object-fit:cover;border-radius:8px;display:block;}
.ae-post h3{font-family:Georgia,'Times New Roman',serif;font-size:20px;line-height:1.3;margin:12px 0 8px;font-weight:700;}
.ae-post h3 a{color:#111111;text-decoration:none;}
.ae-post h3 a:hover{color:#2E6B3E;}
.ae-post p{font-size:15px;line-height:1.55;color:#333333;margin:0;}
@media (max-width:980px){.ae-tres{grid-template-columns:1fr;gap:22px;}.ae-post img{height:200px;}}
</style>
<script id="ae-tres-js">(function(){fetch("/wp-json/wp/v2/posts?per_page=6&_embed=1&orderby=date&order=desc",{cache:"no-store"}).then(function(r){return r.json()}).then(function(l){if(!Array.isArray(l)){return;}if(!l.length){return;}var caja=document.getElementById("ae-tres");if(!caja){return;}var M=["Ene","Feb","Mar","Abr","May","Jun","Jul","Ago","Sep","Oct","Nov","Dic"];var h="";var n=0;l.forEach(function(p){if(n>=3){return;}n++;var img="";try{var m=p._embedded["wp:featuredmedia"];if(m){if(m[0]){if(m[0].source_url){img=m[0].source_url;}}}}catch(e){}var ex="";var d=document.createElement("div");d.innerHTML=p.excerpt.rendered;ex=d.textContent.trim();h+='<article class="ae-post">';if(img){h+='<a href="'+p.link+'"><img src="'+img+'" alt="" /></a>';}h+='<h3 class="ae-post-tit"><a href="'+p.link+'">'+p.title.rendered+'</a></h3><p class="ae-post-ex">'+ex+'</p></article>';});if(h){caja.innerHTML=h;}}).catch(function(){})})();</script>
'@

$iIni = $c.IndexOf('<div class="ae-dos-col">')
$iFin = $c.IndexOf('<div class="ae-amenidades">')
if ($iIni -gt 0 -and $iFin -gt $iIni) {
  $c = $c.Substring(0, $iIni) + $nuevo + "`n" + $c.Substring($iFin)
  Write-Host 'bloque de analisis reemplazado'
} else {
  Write-Host 'no encontre el bloque de dos columnas'
}

# 4) quitar la seccion "Ultimos analisis" (queda duplicada con los tres de arriba)
$iU = $c.IndexOf('<h2 class="ae-titulo-seccion" style="margin-top:40px;">')
if ($iU -gt 0) {
  $iV = $c.IndexOf('<div class="ae-ver-todos">', $iU)
  if ($iV -gt $iU) {
    $iC = $c.IndexOf('</div>', $iV)
    if ($iC -gt 0) {
      $c = $c.Substring(0, $iU) + $c.Substring($iC + 6)
      Write-Host 'seccion Ultimos analisis quitada'
    }
  }
}
$c = [regex]::Replace($c, '<script id="ae-refresco">[\s\S]*?</script>', '')

$json = @{ content = $c } | ConvertTo-Json -Depth 5 -Compress
Invoke-RestMethod -Uri ("https://" + $domain + "/wp-json/wp/v2/pages/472") -Method Post -Headers $headers -Body ([Text.Encoding]::UTF8.GetBytes($json)) -TimeoutSec 90 | Out-Null
Write-Host ('portada reescrita: ' + $orig + ' -> ' + $c.Length)

# 5) la pagina Peru en cifras pasa a redirigir a la portada
$redir = '<div style="max-width:620px;margin:70px auto;text-align:center;font-family:Georgia,serif;">' +
  '<p style="font-size:20px;">Los datos de Per' + [char]0x00FA + ' frente a la regi' + [char]0x00F3 + 'n est' + [char]0x00E1 + 'n ahora en la portada.</p>' +
  '<p><a style="font-size:17px;color:#2E6B3E;" href="https://hugogabrielamarillo.com/#datos-peru">Ir a los indicadores ' + [char]0x2192 + '</a></p>' +
  '</div>' +
  '<script>if(location.hostname.indexOf("hugogabrielamarillo")>=0){setTimeout(function(){location.replace("https://hugogabrielamarillo.com/#datos-peru");},600);}</script>'
$json2 = @{ content = $redir; status = 'publish' } | ConvertTo-Json -Depth 5 -Compress
Invoke-RestMethod -Uri ("https://" + $domain + "/wp-json/wp/v2/pages/1146") -Method Post -Headers $headers -Body ([Text.Encoding]::UTF8.GetBytes($json2)) -TimeoutSec 90 | Out-Null
Write-Host 'peru-en-cifras redirige a la portada'
