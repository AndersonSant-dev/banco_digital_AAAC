# Executa o backend MIPS no MARS, sem abrir janela.
#
# Uso (a partir da raiz do projeto):
#     .\scripts\executar_banco.ps1 -Comando "INFO"
#     .\scripts\executar_banco.ps1 -Comando "CAD;ana;1234;00000000000"

param(
    [Parameter(Mandatory = $true)]
    [string]$Comando
)

$ErrorActionPreference = "Stop"

$raiz      = Split-Path -Parent $PSScriptRoot
$jar       = Join-Path $raiz "Mars4_5.jar"
$asm       = Join-Path $raiz "banco\banco.asm"
$pastaDados = Join-Path $raiz "dados"
$comando   = Join-Path $pastaDados "comando.txt"
$resposta  = Join-Path $pastaDados "resposta.txt"

New-Item -ItemType Directory -Force -Path $pastaDados | Out-Null

# Grava o comando em UTF-8 sem BOM, com quebra de linha no fim.
$utf8SemBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($comando, "$Comando`n", $utf8SemBom)

# Remove a resposta anterior para nao ler resultado velho.
if (Test-Path $resposta) { Remove-Item $resposta -Force }

Push-Location $raiz
try {
    java -jar $jar nc $asm | Out-Null
} finally {
    Pop-Location
}

if (-not (Test-Path $resposta)) {
    Write-Error "O backend nao gerou dados/resposta.txt"
    exit 1
}

Get-Content $resposta -Raw
