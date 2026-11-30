$base = 'D:\OpenCode_Gabriel'
$domain = ([IO.File]::ReadAllText((Join-Path $base "tools\domain.txt"))).Trim()
$usuario = "hugogabrielac"
if (Test-Path (Join-Path $base ".secrets\wordpress_usuario.txt")) {
  $u = ([IO.File]::ReadAllText((Join-Path $base ".secrets\wordpress_usuario.txt"))).Trim()
  if ($u) { $usuario = $u }
}
$pass = ([IO.File]::ReadAllText((Join-Path $base ".secrets\wordpress_app_password.txt"))).Trim()
$basico = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("$usuario`:$pass"))
$headers = @{ "Authorization" = "Basic $basico"; "Content-Type" = "application/json; charset=utf-8"; "User-Agent" = "Actualidad Economica" }

function JsonSeguro([string]$texto) {
  $sb = New-Object Text.StringBuilder
  foreach ($ch in $texto.ToCharArray()) {
    $n = [int][char]$ch
    if ($n -lt 32) { continue }
    if ($n -gt 126) { [void]$sb.Append('\u' + $n.ToString('x4')) }
    elseif ($ch -eq '"') { [void]$sb.Append('\"') }
    elseif ($ch -eq '\') { [void]$sb.Append('\\') }
    else { [void]$sb.Append($ch) }
  }
  return $sb.ToString()
}

$e = [char]0x00E9
$i = [char]0x00ED
$o = [char]0x00F3
$u = [char]0x00FA
$a = [char]0x00E1

$textos = @(
  @{ id = 1146; t = ('Diecinueve indicadores para comparar la econom' + $i + 'a peruana con Chile, Colombia, M' + $e + 'xico, Brasil y Argentina: inflaci' + $o + 'n, crecimiento, reservas, exportaciones, deuda p' + $u + 'blica y riesgo pa' + $i + 's, con la fuente de cada dato.') },
  @{ id = 723; t = ('An' + $a + 'lisis de econom' + $i + 'a, comercio internacional y pol' + $i + 'ticas p' + $u + 'blicas en Per' + $u + ', Am' + $e + 'rica Latina y Europa, con datos propios y fuentes verificables.') },
  @{ id = 472; t = ('Datos de Per' + $u + ' frente a Am' + $e + 'rica Latina y an' + $a + 'lisis de econom' + $i + 'a, comercio internacional y defensa, con fuentes verificables.') }
)

foreach ($x in $textos) {
  $json = '{"excerpt":"' + (JsonSeguro $x.t) + '"}'
  $bytes = [Text.Encoding]::ASCII.GetBytes($json)
  try {
    Invoke-RestMethod -Uri ('https://' + $domain + '/wp-json/wp/v2/pages/' + $x.id) -Method Post -Headers $headers -Body $bytes -TimeoutSec 60 | Out-Null
    Write-Host ('excerpt ' + $x.id + ' -> ' + $x.t)
  } catch {
    Write-Host ('error ' + $x.id + ': ' + $_.Exception.Message)
  }
}
