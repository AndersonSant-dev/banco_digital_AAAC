### Banco Digital AAAC

## Telas

- Login
- Cadastro

- Tela com as informações da conta e funcionalidades
    - Tela Pix
    - Tela Caixinha turbo
    - Tela Recarga
    - Tela Empréstimo

- Tela ADMIN

## Tela De Cadastro
    - Nome
    - Senha
    - Cpf

## Tela de login 
    - Nome
    - Senha

## Tela principal

- Nome do dono da conta centralizado em cima
- Saldo da conta centralizado em cima 

 # Pix 
    - Pagar conta com qrcode
    - Cadastrar Chave pix
 
 # Caixinhas
    - Caixinha Turbo
    - guardar na caixinha turbo
    - resgatar da caixinha turbo
 
 # Cartão de crédito
    - Pagar cartão
    - ver Limite de cartão
 
 # Recarga de celular
    - Recarga de celular
        - Operadora
        - Número
        - Valor da recarga 

 # Empréstimos
    - Pegar Emprestimo
    - Pagar Emprestimo com juros
    - Renegociar emprestimo (Com juros)
 
 # Simulação de deposito
    - Valor
    - Nome do usuário da conta creditóra
    - Descrição do relatório: Pix <Valor> Remetente <Nome Do Usuário>

 # Extrato
    - Exibir extrato

 # Botão Sair

## Tela ADMIN
    - login Padrão (
        - Nome: ADMIN
        - Senha: 0000
    )
    - Mostrar todas as contas cadastradas

## Opcional

- Interface gráfica (Tkinter/Swing/)
- Tela ADMIN

## OBS

- As telas irão recarregar na mesma tela a cada chamada nova das telas e funcionalidades
- 

---

# Plano de construção

## Estrutura final

```
banco-digital-aaac/
├─ backend/
│  ├─ banco.asm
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

## Convenções do projeto

- **separador de campos:** `|` (pipe)
- **dinheiro:** sempre em centavos, inteiro (ex.: `R$ 12,34` = `1234`)
- **pastas:** `backend/` para Assembly, `frontend/` para Python/Tkinter
- **arquivos de troca:** `dados/entrada.txt` (Python grava, MIPS lê) e `dados/saida.txt` (MIPS grava, Python lê)
- **resposta de sucesso:** `OK|campo1|campo2`
- **resposta de erro:** `ERRO|codigo|mensagem`
- **execução:** sempre a partir da raiz do projeto (os caminhos de `dados/` são relativos a ela)

`Mars4_5.jar` 

## Arquivos 

frontend/principal.py 
frontend/ponte.py 
frontend/telas.py
frontend/tema.py 
backend/banco.asm 

## Nomes internos

Classes Python:

```
Aplicativo
Tela
TelaDeFormulario
TelaDeLogin
TelaDeCadastro
TelaPrincipal
TelaDeArea
ErroDaPonte
Resultado
Conta
```

Funções e métodos Python:

```
formatar_dinheiro
converter_dinheiro
executar_operacao
mostrar
entrar
sair
construir
chamar_banco
mostrar_mensagem
```

Rótulos do assembly:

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

---

## Etapa 1 — Fundação do backend em assembly

Montar `banco.asm` do zero: seção de dados, leitura de `entrada.txt`, separação de campos por `|`, tabela de despacho, buffer de resposta, conversão texto↔inteiro e saída padrão `OK`/`ERRO`.

**Aprendizado:** syscalls de arquivo do MARS, layout de memória, ponteiros, operações byte a byte, pilha, convenção de chamada, `atoi`/`itoa`, controle de buffers.

## Etapa 2 — Contas e persistência em assembly

Implementar `ler_arquivo`, `escrever_arquivo`, `procurar_conta`, `carregar_conta`, `salvar_conta`. Formato de registro em `contas.txt`. Operações `CAD`, `LOGIN`, `INFO`. Extrato em append.

**Aprendizado:** projeto de banco texto, leitura e reescrita completa do arquivo, busca sequencial, comparação de campos, códigos de erro, separadores e integridade de linha.

## Etapa 3 — Aplicação Python base

Criar `tema.py`, `ponte.py`, `principal.py` e as três telas iniciais: login, cadastro e painel. Ponte escreve `entrada.txt`, roda o MARS e lê `saida.txt`. Troca de Frames na mesma janela.

**Aprendizado:** estrutura de Frames no Tkinter, ciclo de vida de tela, subprocess para o MARS, protocolo por arquivo, formatação de centavos, estado da sessão.

## Etapa 4 — Operações financeiras

No assembly: `GUARDAR`, `RESGATAR`, `DEPOSITO`, `QR`, `CHAVE`, `COMPRA`, `FATURA`, `RECARGA`. No Python: telas de Pix, Caixinha, Cartão, Recarga e Depósito.

**Aprendizado:** aritmética inteira de dinheiro, validação de saldo e limite, escrita de extrato, reaproveitamento de tela de formulário, comunicação de valores em centavos.

## Etapa 5 — Empréstimos, extrato, admin e fechamento

No assembly: `EMPPEGAR`, `EMPPAGAR`, `EMPRENEG`, `LISTAR`. No Python: telas de empréstimo, extrato com tabela e painel administrativo. Revisão de nomes, mapa de erros e README.

**Aprendizado:** cálculo de juros com inteiros, tabela `Treeview`, controle de acesso, integração final e consistência do sistema.arquivo: contas, extrato_contas