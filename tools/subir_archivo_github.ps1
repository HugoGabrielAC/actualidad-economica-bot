# Sube un archivo suelto al repo (por defecto el banco de frases)
param([string]$rel = "web/bancos/frases.txt")
$ErrorActionPreference = "Stop"
$base = "D:\OpenCode_Gabriel"
$token = ([IO.File]::ReadAllText((Join-Path $base ".secrets\github_token.txt"))).Trim()
$headers = @{
  "Authorization" = "Bearer " + $token
  "Accept" = "application/vnd.github+json"
  "User-Agent" = "actualidad-economica-bot"
  "X-GitHub-Api-Version" = "2022-11-28"
}
$full = "HugoGabrielAC/actualidad-economica-bot"
$src = Join-Path $base ($rel -replace "/", "\")
if (-not (Test-Path $src)) { $src = Join-Path (Join-Path $base "cloud") ($rel -replace "/", "\") }
$content = [IO.File]::ReadAllText($src)
$b64 = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($content))
$uri = "https://api.github.com/repos/" + $full + "/contents/" + $rel
$cur = $null
try { $cur = Invoke-RestMethod -Uri $uri -Headers $headers -TimeoutSec 60 } catch { }
$body = @{ message = "banco: frases con acentos"; content = $b64 }
if ($cur) { $body.sha = $cur.sha }
Invoke-RestMethod -Uri $uri -Method Put -Headers $headers -Body ([Text.Encoding]::UTF8.GetBytes(($body | ConvertTo-Json))) -ContentType "application/json" -TimeoutSec 90 | Out-Null
Write-Host ("subido: " + $rel)
