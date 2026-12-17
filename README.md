# Banco Digital AAAC

Simulador de banco digital desenvolvido como projeto da disciplina de **Organização e Arquitetura de Computadores** da **Universidade Federal de Sergipe (UFS) — Campus de Itabaiana**.

O sistema tem uma interface gráfica em Python (Tkinter) e delega todas as regras de negócio a um backend em Assembly MIPS, executado no simulador MARS. A comunicação entre as duas partes é feita por arquivos de texto.

## Informações acadêmicas

- **Disciplina:** Organização e Arquitetura de Computadores
- **Instituição:** Universidade Federal de Sergipe (UFS) — Campus de Itabaiana
- **Professor:** André Luís Meneses Silva
- **Alunos:**
  - Anderson Santos Santana
  - Alysson Augusto Peixoto dos Santos
  - Álida Siqueira Perrucho Mittaraquis
  - Cauã Cruz dos Santos

## Funcionalidades

- Cadastro de contas e login
- Consulta de dados da conta
- Depósito
- Cadastro de chave Pix e transferência por chave
- Pagamento simulado por QR Code
- Compras no crédito, controle de limite e pagamento de fatura
- Empréstimos, pagamento de parcelas e renegociação
- Consulta de extrato
- Listagem de contas para administração

## Estrutura do projeto

| Caminho | Descrição |
|---|---|
| `interface/principal.py` | Ponto de entrada da aplicação; janela principal e navegação entre telas |
| `interface/telas.py` | Telas de login, cadastro, menu, operações e administração |
| `interface/ponte.py` | Comunicação com o MARS; converte valores e organiza os dados |
| `interface/tema.py` | Cores, fontes e estilos visuais |
| `backend/banco.asm` | Regras de negócio e persistência em Assembly MIPS |
| `dados/` | Arquivos de contas, extrato e troca de comandos/respostas |
| `Mars4_5.jar` | Simulador MARS usado para executar o backend |

A pasta `dados/` (e seus arquivos) é criada automaticamente pelo programa quando necessário.

## Como rodar

Pré-requisitos:

- Java instalado (necessário para executar o MARS)
- Python 3 com Tkinter

Passos:

1. Clone o repositório e entre na pasta do projeto.
2. Confirme que o `Mars4_5.jar` está na raiz do projeto. Se preferir, defina a variável de ambiente `MARS_JAR` com o caminho do arquivo.
3. Execute:

```bash
python interface/principal.py
```

## Como funciona

1. A interface Python grava a operação em `dados/comando.txt`, no formato `OP;campo1;campo2;...`.
2. O MARS executa `backend/banco.asm` com a pasta de trabalho em `dados/`.
3. O backend processa a operação e grava `dados/resposta.txt` como `OK;dados` ou `ERRO;E_CODIGO`.
4. A interface lê a resposta e atualiza a tela.

Os valores monetários são armazenados em centavos como inteiros de 32 bits. As contas ficam em `dados/contas.txt` e as movimentações em `dados/extrato.txt`.

## Regras principais

- Limite inicial do cartão: R$ 1.000,00.
- Empréstimo máximo: R$ 5.000,00 por contrato, com juros de 10% na contratação e 15% na renegociação.
- O depósito credita apenas a conta do usuário logado.
- A chave Pix é cadastrada por conta; usar `-` remove a chave.
- Valores que ultrapassariam o limite de 32 bits (R$ 21.474.836,47) retornam `E_MAXSALDO`.
- Várias janelas podem ser usadas ao mesmo tempo: as chamadas ao MARS são serializadas e as telas se atualizam automaticamente.
