# Arregla el bloque de analisis destacado: script seguro dentro de un bloque HTML protegido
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

$p = Invoke-RestMethod -Uri ("https://" + $domain + "/wp-json/wp/v2/pages/472?context=edit") -Headers $headers -TimeoutSec 60
$c = [string]$p.content.raw

$i = $c.IndexOf('<div class="ae-destacado">')
$j = $c.IndexOf('<div class="ae-amenidades">')
if ($i -lt 0 -or $j -lt $i) { Write-Host 'no encontre el bloque'; exit 1 }
$bloque = $c.Substring($i, $j - $i)

# quitar restos previos del script y del estilo
$bloque = [regex]::Replace($bloque, '<script id="ae-tres-js">[\s\S]*?</script>', '')
$bloque = [regex]::Replace($bloque, '<style id="ae-portada-css">[\s\S]*?</style>', '')
$bloque = [regex]::Replace($bloque, '<!-- wp:html -->', '')
$bloque = [regex]::Replace($bloque, '<!-- /wp:html -->', '')

$estilo = '<style id="ae-portada-css">.ae-destacado{background:#FFFFFF;border-radius:16px;padding:22px 24px 20px;margin:0 0 26px;box-shadow:0 1px 4px rgba(0,0,0,0.07);}.ae-tres{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:26px;margin:16px 0 4px;}.ae-post{display:flex;flex-direction:column;}.ae-post img{width:100%;height:180px;object-fit:cover;border-radius:8px;display:block;}.ae-post h3{font-family:Georgia,"Times New Roman",serif;font-size:20px;line-height:1.3;margin:12px 0 8px;font-weight:700;}.ae-post h3 a{color:#111111;text-decoration:none;}.ae-post h3 a:hover{color:#2E6B3E;}.ae-post p{font-size:15px;line-height:1.55;color:#333333;margin:0;}@media (max-width:980px){.ae-tres{grid-template-columns:1fr;gap:22px;}.ae-post img{height:200px;}}</style>'

$script = '<script id="ae-tres-js">(function(){fetch("/wp-json/wp/v2/posts?per_page=6&_embed=1&orderby=date&order=desc",{cache:"no-store"}).then(function(r){return r.json()}).then(function(l){if(!Array.isArray(l)){return;}if(!l.length){return;}var caja=document.getElementById("ae-tres");if(!caja){return;}var n=0;var frag=document.createDocumentFragment();l.forEach(function(p){if(n>=3){return;}n=n+1;var art=document.createElement("article");art.className="ae-post";var img="";try{var m=p._embedded["wp:featuredmedia"];if(m){if(m[0]){if(m[0].source_url){img=m[0].source_url;}}}}catch(e){}if(img){var a=document.createElement("a");a.setAttribute("href",p.link);var im=document.createElement("img");im.setAttribute("src",img);im.setAttribute("alt","");im.setAttribute("loading","lazy");a.appendChild(im);art.appendChild(a);}var h3=document.createElement("h3");h3.className="ae-post-tit";var a2=document.createElement("a");a2.setAttribute("href",p.link);a2.innerHTML=p.title.rendered;h3.appendChild(a2);art.appendChild(h3);var pe=document.createElement("p");pe.className="ae-post-ex";var d=document.createElement("div");d.innerHTML=p.excerpt.rendered;pe.textContent=d.textContent.trim();art.appendChild(pe);frag.appendChild(art);});caja.textContent="";caja.appendChild(frag);}).catch(function(){})})();</script>'

$nuevo = '<!-- wp:html -->' + $estilo + "`n" + $bloque.Trim() + "`n" + $script + '<!-- /wp:html -->' + "`n"
$c = $c.Substring(0, $i) + $nuevo + $c.Substring($j)

$json = @{ content = $c } | ConvertTo-Json -Depth 5 -Compress
Invoke-RestMethod -Uri ("https://" + $domain + "/wp-json/wp/v2/pages/472") -Method Post -Headers $headers -Body ([Text.Encoding]::UTF8.GetBytes($json)) -TimeoutSec 90 | Out-Null
Write-Host 'bloque de analisis destacado protegido y script reescrito'
