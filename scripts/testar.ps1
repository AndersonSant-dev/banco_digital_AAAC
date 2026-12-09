# Roda todos os casos de teste do backend.
# Uso (a partir da raiz do projeto): .\scripts\testar.ps1

$ErrorActionPreference = "Stop"

$raiz       = Split-Path -Parent $PSScriptRoot
$jar        = Join-Path $raiz "Mars4_5.jar"
$pastaDados = Join-Path $raiz "dados"
$casos      = Join-Path $raiz "testes\casos"

# Modulos do backend, na ordem de montagem (principal.asm primeiro).
$arquivos = @(
    "backend\principal.asm",
    "backend\arquivo.asm",
    "backend\texto.asm",
    "backend\resposta.asm",
    "backend\conta.asm",
    "backend\extrato.asm",
    "backend\operacoes_conta.asm",
    "backend\operacoes_financeiras.asm",
    "backend\operacoes_emprestimo.asm"
) | ForEach-Object { Join-Path $raiz $_ }

$entrada  = Join-Path $pastaDados "entrada.txt"
$saida    = Join-Path $pastaDados "saida.txt"

New-Item -ItemType Directory -Force -Path $pastaDados | Out-Null

$pastas = Get-ChildItem $casos -Directory -ErrorAction SilentlyContinue
if (-not $pastas) {
    Write-Host "Nenhum caso encontrado em testes\casos." -ForegroundColor Yellow
    exit 0
}

$falhas = 0

foreach ($caso in $pastas) {
    $arquivoEntrada  = Join-Path $caso.FullName "entrada.txt"
    $arquivoEsperado = Join-Path $caso.FullName "esperado.txt"

    if (-not (Test-Path $arquivoEntrada)) { continue }
    if (-not (Test-Path $arquivoEsperado)) { continue }

    Copy-Item $arquivoEntrada $entrada -Force
    if (Test-Path $saida) { Remove-Item $saida -Force }

    Push-Location $raiz
    try {
        java -jar $jar nc $arquivos | Out-Null
    } finally {
        Pop-Location
    }

    $obtido = if (Test-Path $saida) {
        (Get-Content $saida -Raw).Trim()
    } else {
        "<sem resposta>"
    }

    $alvo = (Get-Content $arquivoEsperado -Raw).Trim()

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
