# Plano de construção — Banco Digital AAAC

Como e em que ordem o sistema será construído. O **o quê** está em
[`escopo.md`](escopo.md).

## Estrutura final

```
banco-digital-aaac/
├─ backend/
│  ├─ principal.asm
│  ├─ arquivo.asm
│  ├─ texto.asm
│  ├─ resposta.asm
│  ├─ conta.asm
│  ├─ extrato.asm
│  ├─ operacoes_conta.asm
│  ├─ operacoes_financeiras.asm
│  ├─ operacoes_emprestimo.asm
│  └─ include/
│     ├─ constantes.inc
│     └─ macros.inc
├─ frontend/
│  ├─ principal.py
│  ├─ ponte.py
│  ├─ telas.py
│  └─ tema.py
├─ docs/
├─ testes/
├─ scripts/
├─ Mars4_5.jar
└─ dados/
   ├─ entrada.txt
   ├─ saida.txt
   ├─ contas.txt
   └─ extrato.txt
```

## Módulos do backend

Cada arquivo tem um contrato escrito no próprio cabeçalho. Só
`principal.asm` está implementado; os outros são especificação.

| Arquivo | Responsabilidade |
|---|---|
| `principal.asm` | entrada, `main`, despacho dos comandos |
| `arquivo.asm` | abrir, ler, gravar e anexar arquivos |
| `texto.asm` | medir, comparar, separar campos, converter texto↔inteiro |
| `resposta.asm` | montar `OK\|...` e `ERRO\|codigo\|mensagem` |
| `conta.asm` | procurar, carregar e salvar conta |
| `extrato.asm` | registrar e ler movimentações |
| `operacoes_conta.asm` | `CAD`, `LOGIN`, `INFO`, `DEPOSITO`, `LISTAR` |
| `operacoes_financeiras.asm` | `GUARDAR`, `RESGATAR`, `QR`, `CHAVE`, `COMPRA`, `FATURA`, `RECARGA` |
| `operacoes_emprestimo.asm` | `EMPPEGAR`, `EMPPAGAR`, `EMPRENEG` |

O MARS monta todos como um programa único:

```powershell
java -jar Mars4_5.jar nc backend/principal.asm backend/arquivo.asm ...
```

`principal.asm` vem primeiro porque define `main` e faz os `.include`.
Os scripts já passam a lista completa.

## Convenções do projeto

- **separador de campos:** `|` (pipe)
- **codificação:** UTF-8 sem BOM; acentos permitidos no texto digitado
- **dinheiro:** sempre em centavos, inteiro (ex.: `R$ 12,34` = `1234`)
- **pastas:** `backend/` para Assembly, `frontend/` para Python/Tkinter
- **arquivos de troca:** `dados/entrada.txt` (Python grava, MIPS lê) e `dados/saida.txt` (MIPS grava, Python lê)
- **resposta de sucesso:** `OK|campo1|campo2`
- **resposta de erro:** `ERRO|codigo|mensagem`
- **execução:** sempre a partir da raiz do projeto (os caminhos de `dados/` são relativos a ela)

## Arquivos

| Arquivo | Papel |
|---|---|
| `frontend/principal.py` | ponto de entrada e navegação entre telas |
| `frontend/ponte.py` | comunicação com o MARS |
| `frontend/telas.py` | telas |
| `frontend/tema.py` | cores, fontes e estilos |
| `backend/*.asm` | backend em Assembly MIPS (ver "Módulos do backend") |
| `testes/python/` | testes das funções da ponte (inclui integração com o MARS) |

## Telas e comandos

Mapa entre tela, comando e etapa. Cada linha é uma tela e o comando que ela
chama no backend.

| Tela | Comando | Resposta de sucesso | Backend | Tela |
|---|---|---|---|---|
| Login | `LOGIN` | `OK\|numero` | 2 | ✅ |
| Cadastro | `CAD` | `OK\|numero` | 2 | ✅ |
| Conta (painel) | `INFO` | `OK\|nome\|saldo` | 2 | ✅ |
| Depósito | `DEPOSITO` | `OK\|novo_saldo` | 4 | 4 |
| Pix — pagar | `QR` | `OK\|novo_saldo` | 4 | 4 |
| Pix — chave | `CHAVE` | `OK` | 4 | 4 |
| Caixinha — guardar | `GUARDAR` | `OK\|novo_saldo` | 4 | 4 |
| Caixinha — resgatar | `RESGATAR` | `OK\|novo_saldo` | 4 | 4 |
| Cartão — compra | `COMPRA` | `OK\|novo_saldo` | 4 | 4 |
| Cartão — fatura | `FATURA` | `OK\|valor_fatura` | 4 | 4 |
| Recarga | `RECARGA` | `OK\|novo_saldo` | 4 | 4 |
| Empréstimo — pegar | `EMPPEGAR` | `OK\|novo_saldo` | 5 | 5 |
| Empréstimo — pagar | `EMPPAGAR` | `OK\|novo_saldo` | 5 | 5 |
| Empréstimo — renegociar | `EMPRENEG` | `OK\|novo_valor` | 5 | 5 |
| Extrato | — * | — | 2 * | 5 |
| ADMIN | `LISTAR` | `OK\|numero\|nome\|saldo...` | 5 | 5 |

`✅` = tela já existe. A coluna **Backend** é a etapa em que o comando real
entra; hoje o esqueleto só responde `INFO` sem argumento, com `OK|1|0` fixo.

\* O `extrato.asm` já tem `ler_extrato` contratado (Etapa 2), mas **não existe
comando de extrato no protocolo**. É uma lacuna a resolver na Etapa 5.

## Nomes internos

### Classes Python

```
Aplicativo
Tela
TelaDeFormulario
TelaDeLogin
TelaDeCadastro
TelaPrincipal
TelaDeArea
TelaDeAdministrador
ErroDaPonte
Resultado
Conta
```

### Funções e métodos Python

```
formatar_dinheiro
converter_dinheiro
para_inteiro
montar_comando
interpretar_resposta
verificar_ambiente
executar_operacao
chamar_banco
botao
erro_texto
mostrar
entrar
sair
construir
mostrar_mensagem
aviso_de_previa
```

### Rótulos do Assembly

```
programa_principal
despachar_operacao
tratar_cadastro
carregar_conta
salvar_conta
procurar_conta
adicionar_extrato
escrever_estado_da_conta
ler_arquivo
escrever_arquivo
separar_campos_do_comando
converter_texto_para_inteiro
converter_inteiro_para_texto
iniciar_resposta
```

## Etapas

> Situação em 09-12-2026: Etapa 1 em andamento — leitura, escrita e despacho do
> `INFO` prontos; separação de campos por `|` ainda pendente. Etapa 3 com a base
> pronta (telas e ponte), faltando ligar os comandos reais. Etapas 2, 4 e 5
> pendentes.

### Etapa 1 — Fundação do backend em Assembly

Montar `principal.asm` do zero: seção de dados, leitura de `entrada.txt`, separação
de campos por `|`, tabela de despacho, buffer de resposta, conversão
texto↔inteiro e saída padrão `OK`/`ERRO`.

**Aprendizado:** syscalls de arquivo do MARS, layout de memória, ponteiros,
operações byte a byte, pilha, convenção de chamada, `atoi`/`itoa`, controle de
buffers.

### Etapa 2 — Contas e persistência em Assembly

Implementar `ler_arquivo`, `escrever_arquivo`, `procurar_conta`,
`carregar_conta`, `salvar_conta`. Formato de registro em `contas.txt`.
Operações `CAD`, `LOGIN`, `INFO`. Extrato em append.

**Aprendizado:** projeto de banco texto, leitura e reescrita completa do
arquivo, busca sequencial, comparação de campos, códigos de erro, separadores e
integridade de linha.

### Etapa 3 — Aplicação Python base

Criar `tema.py`, `ponte.py`, `principal.py` e as três telas iniciais: login,
cadastro e painel. Ponte escreve `entrada.txt`, roda o MARS e lê `saida.txt`.
Troca de Frames na mesma janela.

> **Base pronta:** `tema.py`, `ponte.py`, `principal.py` e `telas.py` já têm
> login, cadastro, painel e admin, com testes em `testes/python/`. Falta apenas
> ligar os comandos reais, que dependem da Etapa 2.

**Aprendizado:** estrutura de Frames no Tkinter, ciclo de vida de tela,
subprocess para o MARS, protocolo por arquivo, formatação de centavos, estado da
sessão.

### Etapa 4 — Operações financeiras

No Assembly: `GUARDAR`, `RESGATAR`, `DEPOSITO`, `QR`, `CHAVE`, `COMPRA`,
`FATURA`, `RECARGA`. No Python: telas de Pix, Caixinha, Cartão, Recarga e
Depósito.

**Aprendizado:** aritmética inteira de dinheiro, validação de saldo e limite,
escrita de extrato, reaproveitamento de tela de formulário, comunicação de
valores em centavos.

### Etapa 5 — Empréstimos, extrato, admin e fechamento

No Assembly: `EMPPEGAR`, `EMPPAGAR`, `EMPRENEG`, `LISTAR`. No Python: telas de
empréstimo, extrato com tabela e painel administrativo. Revisão de nomes, mapa
de erros e README.

**Aprendizado:** cálculo de juros com inteiros, tabela `Treeview`, controle de
acesso, integração final e consistência do sistema.
