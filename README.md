# Banco Digital AAAC

Simulação de banco digital com **backend em Assembly MIPS** (executado no MARS) e **interface em Python/Tkinter**.

## Integrantes

- Anderson
- Alysson
- (preencher)
- (preencher)

## Como funciona

A interface não chama o Assembly diretamente. A comunicação é feita por arquivos:

1. `frontend/ponte.py` grava o comando em `dados/entrada.txt`
2. executa o MARS sem abrir janela
3. `backend/principal.asm` lê o comando, processa e grava `dados/saida.txt`
4. `ponte.py` lê a resposta e a tela é atualizada

O contrato entre as duas partes está em [`docs/protocolo.md`](docs/protocolo.md).

## Estrutura

```
banco-digital-aaac/
├── backend/            backend em Assembly MIPS
│   ├── principal.asm   entrada e despacho dos comandos
│   ├── *.asm           modulos (contratos por enquanto)
│   └── include/        constantes e macros (.inc)
├── frontend/           interface em Python/Tkinter
├── dados/              arquivos de execução (não versionados)
├── docs/               documentação e decisões
├── testes/             casos de teste do backend
├── scripts/            execução e testes automatizados
└── Mars4_5.jar         simulador
```

## Requisitos

- Java (para o MARS)
- Python 3.10 ou superior

## Como rodar

Sempre a partir da **raiz do projeto**: os caminhos de `dados/` são relativos a ela.

Interface:

```powershell
.\scripts\rodar.ps1
```

Backend isolado (para testar um comando):

```powershell
.\scripts\executar_banco.ps1 -Comando "INFO"
```

Casos de teste:

```powershell
.\scripts\testar.ps1
```

## Documentação

- [Escopo](docs/escopo.md) — o que o sistema deve ter
- [Plano de construção](docs/plano.md) — como e em que ordem
- [Protocolo interface ↔ backend](docs/protocolo.md)
- [Arquitetura](docs/arquitetura.md)
- [Decisões](docs/decisoes.md)
- [Publicação das branches](docs/publicacao.md)
- [Como contribuir](CONTRIBUTING.md)
