# Abre a interface do Banco Digital AAAC.
# Uso (a partir da raiz do projeto): .\scripts\rodar.ps1

$ErrorActionPreference = "Stop"

$raiz = Split-Path -Parent $PSScriptRoot

Push-Location $raiz
try {
    python -m frontend.principal
} finally {
    Pop-Location
}
