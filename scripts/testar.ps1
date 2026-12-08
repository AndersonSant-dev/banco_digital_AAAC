# Roda todos os casos de teste do backend.
# Uso (a partir da raiz do projeto): .\scripts\testar.ps1

$ErrorActionPreference = "Stop"

$raiz       = Split-Path -Parent $PSScriptRoot
$jar        = Join-Path $raiz "Mars4_5.jar"
$asm        = Join-Path $raiz "banco\banco.asm"
$pastaDados = Join-Path $raiz "dados"
$casos      = Join-Path $raiz "testes\casos"

$comando  = Join-Path $pastaDados "comando.txt"
$resposta = Join-Path $pastaDados "resposta.txt"

New-Item -ItemType Directory -Force -Path $pastaDados | Out-Null

$pastas = Get-ChildItem $casos -Directory -ErrorAction SilentlyContinue
if (-not $pastas) {
    Write-Host "Nenhum caso encontrado em testes\casos." -ForegroundColor Yellow
    exit 0
}

$falhas = 0

foreach ($caso in $pastas) {
    $entrada  = Join-Path $caso.FullName "entrada.txt"
    $esperado = Join-Path $caso.FullName "esperado.txt"

    if (-not (Test-Path $entrada)) { continue }
    if (-not (Test-Path $esperado)) { continue }

    Copy-Item $entrada $comando -Force
    if (Test-Path $resposta) { Remove-Item $resposta -Force }

    Push-Location $raiz
    try {
        java -jar $jar nc $asm | Out-Null
    } finally {
        Pop-Location
    }

    $obtido = if (Test-Path $resposta) {
        (Get-Content $resposta -Raw).Trim()
    } else {
        "<sem resposta>"
    }

    $alvo = (Get-Content $esperado -Raw).Trim()

    if ($obtido -eq $alvo) {
        Write-Host "OK    $($caso.Name)" -ForegroundColor Green
    } else {
        Write-Host "FALHA $($caso.Name)" -ForegroundColor Red
        Write-Host "      esperado: $alvo"
        Write-Host "      obtido:   $obtido"
        $falhas++
    }
}

if ($falhas -gt 0) {
    Write-Host "$falhas caso(s) falharam." -ForegroundColor Red
    exit 1
}

Write-Host "Todos os casos passaram." -ForegroundColor Green
