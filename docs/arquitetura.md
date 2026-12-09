# Arquitetura

## Visão geral

```
+-------------------------+          +---------------------------+
|  frontend/ (Python)     |          |  backend/ (MIPS no MARS)  |
|                         |          |                           |
|  telas.py / principal   |          |                           |
|          |              |          |                           |
|      ponte.py ----------+--------> |  dados/entrada.txt        |
|                         |          |        |                  |
|                         |          |        v                  |
|                         |          |  principal.asm processa   |
|                         |          |        |                  |
|      ponte.py <---------+--------- |  dados/saida.txt          |
+-------------------------+          +---------------------------+
```

## Responsabilidades

| Camada | Onde | Faz | Não faz |
|---|---|---|---|
| Telas | `frontend/principal.py`, `frontend/telas.py` | desenhar, coletar dados, navegar | regra de negócio |
| Ponte | `frontend/ponte.py` | grava comando, executa o MARS, lê resposta | desenhar tela |
| Backend | `backend/*.asm` | contas, saldo, persistência, extrato | interface |

A separação que mais importa é **ponte × telas**: as telas nunca chamam
`subprocess`. Se a forma de integração mudar, mexe-se em um arquivo só.

## Por que arquivo e não chamada direta

O MARS é um simulador em Java e não expõe função para o Python. A troca por
arquivo é o caminho mais simples e confiável, e já foi validado na prática:

- o MARS executa sem abrir janela (`java -jar Mars4_5.jar nc backend/principal.asm`)
- o programa em MIPS lê e grava arquivos (syscalls 13 a 16)
- o tratamento de erro chega até a interface (`ERRO|codigo|mensagem`)
- `.include` funciona e é resolvido relativo ao arquivo

## Fluxo de uma operação

1. o usuário clica em algo na tela
2. `ponte.py` grava `dados/entrada.txt`
3. `ponte.py` executa o MARS sem janela
4. `principal.asm` lê o comando, processa e grava `dados/saida.txt`
5. `ponte.py` lê a resposta
6. a tela é atualizada

## Persistência

O MARS reinicia a memória a cada execução, então **todo estado do banco fica em
arquivo**:

| Arquivo | Conteúdo |
|---|---|
| `dados/contas.txt` | contas cadastradas (nome, senha, cpf, saldo) |
| `dados/extrato.txt` | movimentações, em modo append |

## Custos conhecidos

| Custo | Impacto | Mitigação |
|---|---|---|
| ~1 s por operação | a JVM sobe a cada chamada | mostrar "Processando..." na tela |
| dois cliques rápidos | dois MARS escrevendo os mesmos arquivos | desabilitar o botão durante a chamada |
| resposta antiga em `saida.txt` | poderia ler resultado velho | apagar `saida.txt` antes de executar |

## Regras de execução

- o MARS deve ser executado com o diretório de trabalho na **raiz do projeto**
- os caminhos em `principal.asm` são relativos a essa raiz (`dados/...`)
- o `.include` é relativo ao próprio arquivo, então não depende do `cwd`
