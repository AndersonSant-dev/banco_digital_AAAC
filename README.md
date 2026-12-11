# Banco Digital AAAC

Simulação de banco digital com **backend em Assembly MIPS** (executado no MARS) e **interface em Python/Tkinter**.

## Estado atual

Branch de estrutura, ainda não mesclada na `main`. O que existe hoje:

| Parte | Estado |
|---|---|
| Backend: ler `entrada.txt`, despachar `INFO`, gravar `saida.txt` | ✅ funciona no MARS |
| Testes automatizados do backend | ✅ 3 casos |
| Contratos dos demais módulos (`backend/*.asm`) | 📄 documentados, ainda sem código |
| `contas.txt` e `extrato.txt` | ⏳ Etapa 2 |
| Interface Tkinter (`frontend/`) | ✅ Etapa 3 base — login, cadastro, conta e admin |
| Testes da ponte em Python | ✅ 20 testes, 4 deles contra o MARS |

Consequência prática: `rodar.ps1` abre a janela e o botão **Testar backend**
prova a comunicação com o MARS. Como o backend ainda só implementa `INFO`,
`LOGIN`, `CAD` e as operações financeiras respondem com erro do protocolo. As
telas de conta e admin têm uma **prévia com dados fictícios**, marcada na
própria tela, para permitir navegar antes da Etapa 2.

## Integrantes

- Álida
- Alysson
- Anderson
- Cauã

## Como funciona

A interface não chama o Assembly diretamente. A comunicação é feita por arquivos:

1. `frontend/ponte.py` grava o comando em `dados/entrada.txt`
2. executa o MARS sem abrir janela
3. `backend/principal.asm` lê o comando, processa e grava `dados/saida.txt`
4. `ponte.py` lê a resposta e a tela é atualizada

O contrato entre as duas partes está em [`docs/protocolo.md`](docs/protocolo.md).

A interface é toda em português e **aceita acentos** nos nomes digitados. O
texto trafega em UTF-8 sem BOM e volta para a tela sem conversão, então
`João da Silva` chega ao backend e retorna igual. Os `.asm` continuam em ASCII:
acentos aparecem apenas nos dados, nunca no código do protocolo.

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
├── testes/             casos do backend e testes da ponte
├── scripts/            execução e testes automatizados
└── Mars4_5.jar         simulador
```

## Requisitos

- Java 8 ou superior (para o MARS)
- Python 3.10 ou superior
- Tkinter: já vem no Windows e no macOS; no Linux, `sudo apt install python3-tk`

O projeto não usa nenhuma biblioteca externa de Python.

## Como rodar

Sempre a partir da **raiz do projeto**: os caminhos de `dados/` são relativos a ela.

Backend isolado (funciona hoje):

```powershell
.\scripts\executar_banco.ps1 -Comando "INFO"
```

Casos de teste (backend e ponte):

```powershell
.\scripts\testar.ps1
```

Interface:

```powershell
.\scripts\rodar.ps1
```

Na tela de login, o botão **Testar backend** executa `INFO` e mostra a resposta
`OK|1|0`. Os comandos `CAD`, `LOGIN`, `DEPOSITO` e os demais entram nas Etapas
2, 4 e 5; até lá a interface mostra o erro devolvido pelo próprio backend.

## Documentação

- [Escopo](docs/escopo.md) — o que o sistema deve ter
- [Plano de construção](docs/plano.md) — como e em que ordem
- [Protocolo interface ↔ backend](docs/protocolo.md)
- [Arquitetura](docs/arquitetura.md)
- [Decisões](docs/decisoes.md)
- [Publicação das branches](docs/publicacao.md)
- [Como contribuir](CONTRIBUTING.md)
