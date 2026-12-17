# =====================================================================
#  BANCO DIGITAL AAAC - Nucleo de Regras de Negocio (MARS / MIPS32)
# ---------------------------------------------------------------------
#  Protocolo com o Python (via arquivos na pasta dados/):
#     entrada : comando.txt   ->  OP;campo1;campo2;...\n
#     saida   : resposta.txt  ->  OK[;dados]\n[linhas...]   ou   ERRO;E_CODIGO
#  Persistencia:
#     contas.txt   : nome;cpf;senha;saldo;limite;fatura;emprestimo;chave
#     extrato.txt  : nome;descricao;sinal;valor      (valores em CENTAVOS)
#
#  Operacoes:
#     CAD       nome;cpf;senha
#     LOGIN     nome;senha
#     INFO      nome
#     DEPOSITO  nome;valor;descricao
#     CHAVE     nome;chave
#     PIX       nome_origem;valor;chave_destino;descricao
#     QR        nome;valor;descricao
#     COMPRA    nome;valor;descricao
#     FATURA    nome;valor;descricao
#     EMPPEGAR  nome;valor;descricao
#     EMPPAGAR  nome;valor;descricao
#     EMPRENEG  nome;;descricao
#     EXTRATO   nome
#     LISTAR    ADMIN;0000
# =====================================================================

.data
# Constantes do banco (carregadas com lw)
limite_inicial:  .word 100000      # R$ 1.000,00 de limite inicial
max_emprestimo:  .word 500000      # R$ 5.000,00 maximo por emprestimo
limite_mul10:    .word 214748364   # maior valor seguro antes de *10 (INT_MAX/10)

# Vetor contiguo da conta carregada (localidade espacial: base + deslocamento)
# 0($s0)=saldo, 4($s0)=limite, 8($s0)=fatura, 12($s0)=emprestimo
dados_conta:     .word 0, 0, 0, 0

# Ponteiros de controle da conta e da resposta
ptr_resp:        .word 0           # ponteiro de escrita em buf_resp
linha_conta:     .word 0           # inicio da linha da conta em buf_arquivo
fim_linha_conta: .word 0           # primeiro byte apos o '\n' da conta
chave_conta:     .word 0           # ponteiro para o campo chave em buf_arquivo
fim_chave:       .word 0           # fim do conteudo da chave (antes de \r/\n/\0)
nova_chave:      .word 0           # se != 0, substitui a chave ao salvar

# Tabela de potencias de 10 para conversao decimal sem div/mul
pot10:           .word 1000000000, 100000000, 10000000, 1000000, 100000, 10000, 1000, 100, 10, 1, 0

# Nomes dos comandos recebidos do Python
cmd_cad:         .asciiz "CAD"
cmd_login:       .asciiz "LOGIN"
cmd_info:        .asciiz "INFO"
cmd_dep:         .asciiz "DEPOSITO"
cmd_chave:       .asciiz "CHAVE"
cmd_pix:         .asciiz "PIX"
cmd_qr:          .asciiz "QR"
cmd_comp:        .asciiz "COMPRA"
cmd_fat:         .asciiz "FATURA"
cmd_epeg:        .asciiz "EMPPEGAR"
cmd_epag:        .asciiz "EMPPAGAR"
cmd_eren:        .asciiz "EMPRENEG"
cmd_ext:         .asciiz "EXTRATO"
cmd_list:        .asciiz "LISTAR"

# Arquivos e strings fixas
arq_cmd:         .asciiz "comando.txt"
arq_resp:        .asciiz "resposta.txt"
arq_contas:      .asciiz "contas.txt"
arq_extrato:     .asciiz "extrato.txt"
txt_quebra:      .asciiz "\n"

txt_ok:          .asciiz "OK"
txt_erro:        .asciiz "ERRO;"
txt_admin:       .asciiz "ADMIN"
txt_senha_admin: .asciiz "0000"
txt_sem_chave:   .asciiz "-"
txt_vazio:       .asciiz ""

# Codigos de erro
err_campos:      .asciiz "E_CAMPOS"
err_reservado:   .asciiz "E_RESERVADO"
err_existe:      .asciiz "E_EXISTE"
err_login:       .asciiz "E_LOGIN"
err_sem_conta:   .asciiz "E_NAOACC"
err_valor:       .asciiz "E_VALOR"
err_saldo:       .asciiz "E_SALDO"
err_limite:      .asciiz "E_LIMITE"
err_sem_fatura:  .asciiz "E_SEMFATURA"
err_excede:      .asciiz "E_EXCEDE"
err_tem_divida:  .asciiz "E_TEMDIVIDA"
err_sem_divida:  .asciiz "E_SEMDIVIDA"
err_lim_emp:     .asciiz "E_LIMEMP"
err_acesso:      .asciiz "E_ACESSO"
err_chave:       .asciiz "E_CHAVE"
err_maxsaldo:    .asciiz "E_MAXSALDO"
err_op_inv:      .asciiz "E_OPINV"

.align 2
vet_campos:      .space 32         # ate 8 campos por comando
buf_cmd:         .space 32768      # leitura de comando.txt (ate 30000 bytes)
buf_linha:       .space 65536      # linhas montadas para arquivos/extrato
buf_arquivo:     .space 32768      # leitura de contas.txt/extrato.txt
buf_saida:       .space 65536      # reescrita de contas.txt e apoio
buf_resp:        .space 32768      # resposta final (OK/ERRO)

.text
.globl principal

# =====================================================================
#  PRINCIPAL: garante arquivos, le comando.txt e seleciona a operacao
# =====================================================================
principal:
    la   $a0, arq_contas
    jal  garantir_arquivo
    la   $a0, arq_extrato
    jal  garantir_arquivo

    la   $a0, arq_cmd
    la   $a1, buf_cmd
    jal  ler_arquivo
    jal  separar_comando

    li   $a0, 0
    jal  obter_argumento
    add  $s0, $v0, $zero           # $s0 = string da operacao

    add  $a0, $s0, $zero
    la   $a1, cmd_cad
    jal  comparar_strings
    beq  $v0, $zero, op_cadastrar

    add  $a0, $s0, $zero
    la   $a1, cmd_login
    jal  comparar_strings
    beq  $v0, $zero, op_entrar

    add  $a0, $s0, $zero
    la   $a1, cmd_info
    jal  comparar_strings
    beq  $v0, $zero, op_consultar_info

    add  $a0, $s0, $zero
    la   $a1, cmd_dep
    jal  comparar_strings
    beq  $v0, $zero, op_depositar

    add  $a0, $s0, $zero
    la   $a1, cmd_chave
    jal  comparar_strings
    beq  $v0, $zero, op_definir_chave

    add  $a0, $s0, $zero
    la   $a1, cmd_pix
    jal  comparar_strings
    beq  $v0, $zero, op_enviar_pix

    add  $a0, $s0, $zero
    la   $a1, cmd_qr
    jal  comparar_strings
    beq  $v0, $zero, op_pagar_qr

    add  $a0, $s0, $zero
    la   $a1, cmd_comp
    jal  comparar_strings
    beq  $v0, $zero, op_comprar_credito

    add  $a0, $s0, $zero
    la   $a1, cmd_fat
    jal  comparar_strings
    beq  $v0, $zero, op_pagar_fatura

    add  $a0, $s0, $zero
    la   $a1, cmd_epeg
    jal  comparar_strings
    beq  $v0, $zero, op_pegar_emprestimo

    add  $a0, $s0, $zero
    la   $a1, cmd_epag
    jal  comparar_strings
    beq  $v0, $zero, op_pagar_emprestimo

    add  $a0, $s0, $zero
    la   $a1, cmd_eren
    jal  comparar_strings
    beq  $v0, $zero, op_renegociar_emprestimo

    add  $a0, $s0, $zero
    la   $a1, cmd_ext
    jal  comparar_strings
    beq  $v0, $zero, op_consultar_extrato

    add  $a0, $s0, $zero
    la   $a1, cmd_list
    jal  comparar_strings
    beq  $v0, $zero, op_listar_contas

    j    erro_op_inv

# =====================================================================
#  SAIDAS DE ERRO E FINALIZACAO
# =====================================================================
erro_campos:     la $a0, err_campos
                 j  sair_erro
erro_reservado:  la $a0, err_reservado
                 j  sair_erro
erro_existe:     la $a0, err_existe
                 j  sair_erro
erro_login:      la $a0, err_login
                 j  sair_erro
erro_sem_conta:  la $a0, err_sem_conta
                 j  sair_erro
erro_valor:      la $a0, err_valor
                 j  sair_erro
erro_saldo:      la $a0, err_saldo
                 j  sair_erro
erro_limite:     la $a0, err_limite
                 j  sair_erro
erro_sem_fatura: la $a0, err_sem_fatura
                 j  sair_erro
erro_excede:     la $a0, err_excede
                 j  sair_erro
erro_tem_divida: la $a0, err_tem_divida
                 j  sair_erro
erro_sem_divida: la $a0, err_sem_divida
                 j  sair_erro
erro_lim_emp:    la $a0, err_lim_emp
                 j  sair_erro
erro_acesso:     la $a0, err_acesso
                 j  sair_erro
erro_chave:      la $a0, err_chave
                 j  sair_erro
erro_maxsaldo:   la $a0, err_maxsaldo
                 j  sair_erro
erro_op_inv:     la $a0, err_op_inv
                 j  sair_erro

sair_erro:
    add  $s0, $a0, $zero           # $s0 = mensagem de erro
    jal  iniciar_resposta
    la   $a0, txt_erro
    jal  resposta_string
    add  $a0, $s0, $zero
    jal  resposta_string
    j    finalizar

finalizar:
    lw   $t0, ptr_resp
    la   $t1, buf_resp
    sub  $a2, $t0, $t1             # tamanho da resposta em bytes
    la   $a0, arq_resp
    la   $a1, buf_resp
    li   $a3, 1                    # truncar e escrever
    jal  escrever_arquivo
    li   $v0, 10
    syscall

# =====================================================================
#  ROTINAS AUXILIARES DAS OPERACOES
#  Convencao apos preparar_operacao:
#     $s0 = endereco base de dados_conta (0=saldo, 4=lim, 8=fat, 12=emp)
#     $s1 = nome da conta
#     $s2 = valor inteiro (campo 2)
#     $s3 = descricao (campo 3)
# =====================================================================
preparar_operacao:
    addi $sp, $sp, -4
    sw   $ra, 0($sp)

    li   $a0, 1
    jal  obter_argumento
    add  $s1, $v0, $zero           # $s1 = nome

    li   $a0, 2
    jal  obter_argumento
    add  $a0, $v0, $zero
    jal  texto_para_inteiro
    add  $s2, $v0, $zero           # $s2 = valor

    li   $a0, 3
    jal  obter_argumento
    add  $s3, $v0, $zero           # $s3 = descricao

    add  $a0, $s1, $zero
    jal  carregar_conta            # $v0 = 1 se achou, 0 caso contrario
    la   $s0, dados_conta

    lw   $ra, 0($sp)
    addi $sp, $sp, 4
    jr   $ra

# confirmar_operacao(a0 = sinal '+'/'-'/'C'/'R' ou 0 para nao lancar no extrato)
confirmar_operacao:
    addi $sp, $sp, -4
    sw   $a0, 0($sp)

    jal  salvar_conta

    lw   $a3, 0($sp)
    addi $sp, $sp, 4
    beq  $a3, $zero, conf_responder

    add  $a0, $s1, $zero           # nome
    add  $a1, $s3, $zero           # descricao
    add  $a2, $s2, $zero           # valor
    jal  registrar_extrato

conf_responder:
    jal  iniciar_resposta
    la   $a0, txt_ok
    jal  resposta_string
    jal  escrever_estado_conta
    j    finalizar

# =====================================================================
#  OPERACOES DO BANCO
# =====================================================================

# ---- CAD nome;cpf;senha ----
op_cadastrar:
    li   $a0, 1
    jal  obter_argumento
    add  $s1, $v0, $zero           # $s1 = nome

    li   $a0, 2
    jal  obter_argumento
    add  $s2, $v0, $zero           # $s2 = cpf

    li   $a0, 3
    jal  obter_argumento
    add  $s3, $v0, $zero           # $s3 = senha

    lb   $t0, 0($s1)
    beq  $t0, $zero, erro_campos
    lb   $t0, 0($s3)
    beq  $t0, $zero, erro_campos

    add  $a0, $s2, $zero
    jal  cpf_valido
    beq  $v0, $zero, erro_campos

    add  $a0, $s1, $zero
    la   $a1, txt_admin
    jal  comparar_strings
    beq  $v0, $zero, erro_reservado

    la   $a0, arq_contas
    la   $a1, buf_arquivo
    jal  ler_arquivo

    # Se contas.txt existe e nao termina em '\n', grava a quebra antes
    # de anexar, para nao colar a nova conta na ultima linha.
    beq  $v0, $zero, cad_sem_quebra
    la   $t0, buf_arquivo
    add  $t1, $t0, $v0
    lb   $t2, -1($t1)
    li   $t3, 10
    beq  $t2, $t3, cad_sem_quebra
    la   $a0, arq_contas
    la   $a1, txt_quebra
    li   $a2, 1
    li   $a3, 9
    jal  escrever_arquivo
cad_sem_quebra:
    add  $a0, $s1, $zero
    jal  buscar_conta
    bne  $v0, $zero, erro_existe

    # Monta "nome;cpf;senha;0;100000;0;0;-\n" em buf_linha
    la   $a0, buf_linha
    add  $a1, $s1, $zero
    jal  anexar_string

    add  $a0, $v0, $zero
    li   $a1, 59                   # ';'
    jal  anexar_caractere

    add  $a0, $v0, $zero
    add  $a1, $s2, $zero
    jal  anexar_string

    add  $a0, $v0, $zero
    li   $a1, 59
    jal  anexar_caractere

    add  $a0, $v0, $zero
    add  $a1, $s3, $zero
    jal  anexar_string

    add  $a0, $v0, $zero
    li   $a1, 59
    jal  anexar_caractere

    add  $a0, $v0, $zero
    li   $a1, 0                    # saldo = 0
    jal  escrever_numero_campo

    add  $a0, $v0, $zero
    lw   $a1, limite_inicial       # limite = 100000
    jal  escrever_numero_campo

    add  $a0, $v0, $zero
    li   $a1, 0                    # fatura = 0
    jal  escrever_numero_campo

    add  $a0, $v0, $zero
    li   $a1, 0                    # emprestimo = 0
    jal  escrever_numero_campo

    add  $a0, $v0, $zero
    la   $a1, txt_sem_chave        # chave = "-"
    jal  anexar_string

    add  $a0, $v0, $zero
    li   $a1, 10                   # '\n'
    jal  anexar_caractere

    la   $t0, buf_linha
    sub  $a2, $v0, $t0
    la   $a0, arq_contas
    la   $a1, buf_linha
    li   $a3, 9                    # anexar no fim do arquivo
    jal  escrever_arquivo

    jal  iniciar_resposta
    la   $a0, txt_ok
    jal  resposta_string
    j    finalizar

# ---- LOGIN nome;senha ----
op_entrar:
    li   $a0, 1
    jal  obter_argumento
    add  $s1, $v0, $zero           # $s1 = nome

    li   $a0, 2
    jal  obter_argumento
    add  $s2, $v0, $zero           # $s2 = senha

    add  $a0, $s1, $zero
    la   $a1, txt_admin
    jal  comparar_strings
    bne  $v0, $zero, entrar_usuario

    add  $a0, $s2, $zero
    la   $a1, txt_senha_admin
    jal  comparar_strings
    bne  $v0, $zero, erro_login
    j    entrar_ok

entrar_usuario:
    add  $a0, $s1, $zero
    jal  carregar_conta
    beq  $v0, $zero, erro_login

    lw   $a0, linha_conta
    li   $a1, 2                    # campo 2 = senha
    jal  obter_campo

    add  $a1, $v0, $zero
    add  $a0, $s2, $zero
    jal  campo_igual
    beq  $v0, $zero, erro_login

entrar_ok:
    jal  iniciar_resposta
    la   $a0, txt_ok
    jal  resposta_string
    li   $a0, 59
    jal  resposta_caractere
    add  $a0, $s1, $zero
    jal  resposta_string
    j    finalizar

# ---- INFO nome ----
op_consultar_info:
    li   $a0, 1
    jal  obter_argumento
    add  $a0, $v0, $zero
    jal  carregar_conta
    beq  $v0, $zero, erro_sem_conta

    jal  iniciar_resposta
    la   $a0, txt_ok
    jal  resposta_string
    jal  escrever_estado_conta
    j    finalizar

# ---- DEPOSITO nome;valor;descricao (somente na propria conta) ----
op_depositar:
    jal  preparar_operacao
    beq  $v0, $zero, erro_sem_conta

    slt  $t0, $zero, $s2           # 0 < valor ?
    beq  $t0, $zero, erro_valor

    lw   $t0, 0($s0)               # saldo
    li   $t1, 2147483647
    sub  $t1, $t1, $t0             # quanto ainda cabe no saldo
    slt  $t1, $t1, $s2             # espaco < valor ?
    bne  $t1, $zero, erro_maxsaldo
    add  $t0, $t0, $s2
    sw   $t0, 0($s0)

    li   $a0, 43                   # '+'
    j    confirmar_operacao

# ---- CHAVE nome;chave ----
op_definir_chave:
    jal  preparar_operacao
    beq  $v0, $zero, erro_sem_conta

    li   $a0, 2
    jal  obter_argumento
    lb   $t0, 0($v0)
    beq  $t0, $zero, erro_campos
    sw   $v0, nova_chave

    li   $a0, 0                    # sem registro no extrato
    j    confirmar_operacao

# ---- PIX nome_origem;valor;chave_destino;descricao ----
op_enviar_pix:
    jal  preparar_operacao
    beq  $v0, $zero, erro_sem_conta

    slt  $t0, $zero, $s2           # 0 < valor ?
    beq  $t0, $zero, erro_valor

    lb   $t0, 0($s3)               # chave vazia ?
    beq  $t0, $zero, erro_campos

    add  $a0, $s3, $zero
    la   $a1, txt_sem_chave        # "-" nao e uma chave valida
    jal  comparar_strings
    beq  $v0, $zero, erro_chave

    li   $a0, 4
    jal  obter_argumento
    add  $s4, $v0, $zero           # $s4 = descricao

    # Localiza a conta dona da chave no contas.txt ja carregado.
    add  $a0, $s3, $zero
    jal  buscar_conta_por_chave
    beq  $v0, $zero, erro_chave

    # Verifica se o saldo do destinatario comporta o valor antes de debitar
    # a origem (evita estouro de 32 bits e dinheiro "perdido").
    add  $s5, $v0, $zero           # $s5 = linha do destinatario
    add  $a0, $v0, $zero
    li   $a1, 3                    # campo 3 = saldo
    jal  obter_campo
    add  $a0, $v0, $zero
    jal  texto_para_inteiro
    li   $t0, 2147483647
    sub  $t0, $t0, $v0
    slt  $t0, $t0, $s2
    bne  $t0, $zero, erro_maxsaldo

    # Copia o nome do destinatario para buf_linha.
    add  $a0, $s5, $zero
    la   $a1, buf_linha
    jal  copiar_nome_campo

    # Debita a conta de origem.
    lw   $t0, 0($s0)               # saldo
    slt  $t1, $t0, $s2             # saldo < valor ?
    bne  $t1, $zero, erro_saldo
    sub  $t0, $t0, $s2
    sw   $t0, 0($s0)
    jal  salvar_conta

    # Carrega a conta do destinatario (arquivo ja com o debito da origem).
    la   $a0, buf_linha
    jal  carregar_conta
    beq  $v0, $zero, erro_sem_conta

    # Credita o destinatario.
    lw   $t0, 0($s0)
    add  $t0, $t0, $s2
    sw   $t0, 0($s0)
    jal  salvar_conta

    # Extrato do destinatario ("nome" ainda esta no inicio de buf_linha).
    la   $a0, buf_linha
    add  $a1, $s4, $zero
    add  $a2, $s2, $zero
    li   $a3, 43                   # '+'
    jal  registrar_extrato

    # Extrato da origem.
    add  $a0, $s1, $zero
    add  $a1, $s4, $zero
    add  $a2, $s2, $zero
    li   $a3, 45                   # '-'
    jal  registrar_extrato

    # Recarrega a origem para responder o estado atualizado dela.
    add  $a0, $s1, $zero
    jal  carregar_conta
    beq  $v0, $zero, erro_sem_conta

    jal  iniciar_resposta
    la   $a0, txt_ok
    jal  resposta_string
    jal  escrever_estado_conta
    j    finalizar

# ---- QR nome;valor;descricao ----
op_pagar_qr:
    jal  preparar_operacao
    beq  $v0, $zero, erro_sem_conta

    slt  $t0, $zero, $s2
    beq  $t0, $zero, erro_valor

    lw   $t0, 0($s0)               # saldo
    slt  $t1, $t0, $s2             # saldo < valor ?
    bne  $t1, $zero, erro_saldo

    sub  $t0, $t0, $s2
    sw   $t0, 0($s0)

    li   $a0, 45                   # '-'
    j    confirmar_operacao

# ---- COMPRA nome;valor;descricao ----
op_comprar_credito:
    jal  preparar_operacao
    beq  $v0, $zero, erro_sem_conta

    slt  $t0, $zero, $s2
    beq  $t0, $zero, erro_valor

    lw   $t0, 4($s0)               # limite
    lw   $t1, 8($s0)               # fatura
    sub  $t2, $t0, $t1             # disponivel = limite - fatura
    slt  $t3, $t2, $s2             # disponivel < valor ?
    bne  $t3, $zero, erro_limite

    add  $t1, $t1, $s2
    sw   $t1, 8($s0)

    li   $a0, 67                   # 'C'
    j    confirmar_operacao

# ---- FATURA nome;valor;descricao ----
op_pagar_fatura:
    jal  preparar_operacao
    beq  $v0, $zero, erro_sem_conta

    slt  $t0, $zero, $s2
    beq  $t0, $zero, erro_valor

    lw   $t0, 8($s0)               # fatura
    beq  $t0, $zero, erro_sem_fatura
    slt  $t1, $t0, $s2             # fatura < valor ?
    bne  $t1, $zero, erro_excede

    lw   $t2, 0($s0)               # saldo
    slt  $t1, $t2, $s2             # saldo < valor ?
    bne  $t1, $zero, erro_saldo

    sub  $t0, $t0, $s2
    sw   $t0, 8($s0)
    sub  $t2, $t2, $s2
    sw   $t2, 0($s0)

    li   $a0, 45                   # '-'
    j    confirmar_operacao

# ---- EMPPEGAR nome;valor;descricao (juros de 10%) ----
op_pegar_emprestimo:
    jal  preparar_operacao
    beq  $v0, $zero, erro_sem_conta

    slt  $t0, $zero, $s2
    beq  $t0, $zero, erro_valor

    lw   $t0, 12($s0)              # emprestimo atual
    bne  $t0, $zero, erro_tem_divida

    lw   $t1, max_emprestimo
    slt  $t2, $t1, $s2             # max_emprestimo < valor ?
    bne  $t2, $zero, erro_lim_emp

    # Credita o valor solicitado no saldo
    lw   $t0, 0($s0)
    li   $t1, 2147483647
    sub  $t1, $t1, $t0
    slt  $t1, $t1, $s2
    bne  $t1, $zero, erro_maxsaldo
    add  $t0, $t0, $s2
    sw   $t0, 0($s0)

    # Calcula divida = valor + (valor / 10)
    add  $a0, $s2, $zero
    jal  dividir_por_10
    add  $t1, $s2, $v0
    sw   $t1, 12($s0)

    li   $a0, 43                   # '+'
    j    confirmar_operacao

# ---- EMPPAGAR nome;valor;descricao ----
op_pagar_emprestimo:
    jal  preparar_operacao
    beq  $v0, $zero, erro_sem_conta

    slt  $t0, $zero, $s2
    beq  $t0, $zero, erro_valor

    lw   $t0, 12($s0)              # emprestimo
    beq  $t0, $zero, erro_sem_divida
    slt  $t1, $t0, $s2             # emprestimo < valor ?
    bne  $t1, $zero, erro_excede

    lw   $t2, 0($s0)               # saldo
    slt  $t1, $t2, $s2             # saldo < valor ?
    bne  $t1, $zero, erro_saldo

    sub  $t0, $t0, $s2
    sw   $t0, 12($s0)
    sub  $t2, $t2, $s2
    sw   $t2, 0($s0)

    li   $a0, 45                   # '-'
    j    confirmar_operacao

# ---- EMPRENEG nome;;descricao (novos juros de 15% sobre a divida) ----
op_renegociar_emprestimo:
    jal  preparar_operacao
    beq  $v0, $zero, erro_sem_conta

    lw   $t0, 12($s0)              # emprestimo atual
    beq  $t0, $zero, erro_sem_divida

    # Calcula 15% = (3 * emprestimo) / 20
    add  $t1, $t0, $t0             # 2 * emprestimo
    add  $a0, $t1, $t0             # 3 * emprestimo
    jal  dividir_por_20

    lw   $t0, 12($s0)
    add  $s2, $t0, $v0             # nova divida vai para $s2 (extrato)
    sw   $s2, 12($s0)

    li   $a0, 82                   # 'R'
    j    confirmar_operacao

# ---- EXTRATO nome ----
op_consultar_extrato:
    li   $a0, 1
    jal  obter_argumento
    add  $s1, $v0, $zero           # $s1 = nome

    la   $a0, arq_extrato
    la   $a1, buf_arquivo
    jal  ler_arquivo

    jal  iniciar_resposta
    la   $a0, txt_ok
    jal  resposta_string
    li   $a0, 10
    jal  resposta_caractere

    la   $s2, buf_arquivo          # $s2 = cursor de linha
ext_laco:
    lb   $t0, 0($s2)
    beq  $t0, $zero, finalizar

    add  $a0, $s1, $zero
    add  $a1, $s2, $zero
    jal  campo_igual
    beq  $v0, $zero, ext_proximo

    add  $a0, $s2, $zero
    li   $a1, 1                    # pula "nome;"
    jal  obter_campo
    add  $a0, $v0, $zero
    jal  resposta_ate_quebra

ext_proximo:
    add  $a0, $s2, $zero
    jal  fim_da_linha
    add  $s2, $v0, $zero
    j    ext_laco

# ---- LISTAR ADMIN;0000 ----
op_listar_contas:
    li   $a0, 1
    jal  obter_argumento
    add  $a0, $v0, $zero
    la   $a1, txt_admin
    jal  comparar_strings
    bne  $v0, $zero, erro_acesso

    li   $a0, 2
    jal  obter_argumento
    add  $a0, $v0, $zero
    la   $a1, txt_senha_admin
    jal  comparar_strings
    bne  $v0, $zero, erro_acesso

    la   $a0, arq_contas
    la   $a1, buf_arquivo
    jal  ler_arquivo

    jal  iniciar_resposta
    la   $a0, txt_ok
    jal  resposta_string
    li   $a0, 10
    jal  resposta_caractere

    la   $s2, buf_arquivo          # $s2 = cursor de linha
lst_laco:
    lb   $t0, 0($s2)
    beq  $t0, $zero, finalizar

    add  $a0, $s2, $zero
    li   $a1, 2                    # inicio do campo senha
    jal  obter_campo
    sub  $a2, $v0, $s2             # tamanho de "nome;cpf;"

    lw   $a0, ptr_resp
    add  $a1, $s2, $zero
    jal  copiar_bytes
    sw   $v0, ptr_resp

    add  $a0, $s2, $zero
    li   $a1, 3                    # inicio de "saldo;limite;fatura;emprestimo;chave"
    jal  obter_campo
    add  $a0, $v0, $zero
    jal  resposta_ate_quebra

    add  $a0, $s2, $zero
    jal  fim_da_linha
    add  $s2, $v0, $zero
    j    lst_laco

# =====================================================================
#  PERSISTENCIA DE CONTA: carregar_conta / salvar_conta / registrar_extrato
# =====================================================================

# carregar_conta(a0 = nome) -> v0 = 1 achou / 0 nao achou
carregar_conta:
    addi $sp, $sp, -12
    sw   $ra, 0($sp)
    sw   $s0, 4($sp)
    sw   $a0, 8($sp)

    la   $a0, arq_contas
    la   $a1, buf_arquivo
    jal  ler_arquivo

    lw   $a0, 8($sp)
    jal  buscar_conta
    beq  $v0, $zero, cc_falha

    sw   $v0, linha_conta
    add  $a0, $v0, $zero
    jal  fim_da_linha
    sw   $v0, fim_linha_conta

    la   $s0, dados_conta

    lw   $a0, linha_conta
    li   $a1, 3                    # campo 3 = saldo
    jal  obter_campo

    add  $a0, $v0, $zero
    jal  texto_para_inteiro
    sw   $v0, 0($s0)               # saldo

    addi $a0, $v1, 1
    jal  texto_para_inteiro
    sw   $v0, 4($s0)               # limite

    addi $a0, $v1, 1
    jal  texto_para_inteiro
    sw   $v0, 8($s0)               # fatura

    addi $a0, $v1, 1
    jal  texto_para_inteiro
    sw   $v0, 12($s0)              # emprestimo

    addi $v1, $v1, 1
    sw   $v1, chave_conta
    add  $a0, $v1, $zero
    jal  fim_campo
    sw   $v0, fim_chave

    li   $v0, 1
    j    cc_retorno

cc_falha:
    li   $v0, 0

cc_retorno:
    lw   $ra, 0($sp)
    lw   $s0, 4($sp)
    addi $sp, $sp, 12
    jr   $ra

# salvar_conta: atualiza a linha da conta em contas.txt
salvar_conta:
    addi $sp, $sp, -12
    sw   $ra, 0($sp)
    sw   $s0, 4($sp)
    sw   $s1, 8($sp)

    # 1) Copia o trecho anterior a conta
    la   $a1, buf_arquivo
    lw   $t1, linha_conta
    sub  $a2, $t1, $a1
    la   $a0, buf_saida
    jal  copiar_bytes
    add  $s0, $v0, $zero           # $s0 = cursor em buf_saida

    # 2) Copia "nome;cpf;senha;"
    lw   $a0, linha_conta
    li   $a1, 3
    jal  obter_campo
    lw   $t1, linha_conta
    sub  $a2, $v0, $t1
    add  $a1, $t1, $zero
    add  $a0, $s0, $zero
    jal  copiar_bytes

    # 3) Escreve saldo;limite;fatura;emprestimo;
    la   $s1, dados_conta

    add  $a0, $v0, $zero
    lw   $a1, 0($s1)
    jal  escrever_numero_campo

    add  $a0, $v0, $zero
    lw   $a1, 4($s1)
    jal  escrever_numero_campo

    add  $a0, $v0, $zero
    lw   $a1, 8($s1)
    jal  escrever_numero_campo

    add  $a0, $v0, $zero
    lw   $a1, 12($s1)
    jal  escrever_numero_campo
    add  $s0, $v0, $zero

    # 4) Escreve a chave Pix (nova ou antiga)
    lw   $t0, nova_chave
    beq  $t0, $zero, sc_chave_antiga
    add  $a0, $s0, $zero
    add  $a1, $t0, $zero
    jal  anexar_string
    j    sc_quebra_linha

sc_chave_antiga:
    lw   $a1, chave_conta
    lw   $t0, fim_chave
    sub  $a2, $t0, $a1
    add  $a0, $s0, $zero
    jal  copiar_bytes

sc_quebra_linha:
    add  $a0, $v0, $zero
    li   $a1, 10                   # '\n'
    jal  anexar_caractere

    # 5) Anexa o restante do arquivo
    add  $a0, $v0, $zero
    lw   $a1, fim_linha_conta
    jal  anexar_string

    la   $t1, buf_saida
    sub  $a2, $v0, $t1
    la   $a0, arq_contas
    la   $a1, buf_saida
    li   $a3, 1                    # truncar e gravar
    jal  escrever_arquivo

    lw   $ra, 0($sp)
    lw   $s0, 4($sp)
    lw   $s1, 8($sp)
    addi $sp, $sp, 12
    jr   $ra

# registrar_extrato(a0 = nome, a1 = descricao, a2 = valor, a3 = sinal)
registrar_extrato:
    addi $sp, $sp, -16
    sw   $ra, 0($sp)
    sw   $s0, 4($sp)
    sw   $s1, 8($sp)
    sw   $s2, 12($sp)

    add  $s0, $a1, $zero           # descricao
    add  $s1, $a2, $zero           # valor
    add  $s2, $a3, $zero           # sinal

    add  $a1, $a0, $zero           # nome
    la   $a0, buf_linha
    jal  anexar_string

    add  $a0, $v0, $zero
    li   $a1, 59
    jal  anexar_caractere

    add  $a0, $v0, $zero
    add  $a1, $s0, $zero
    jal  anexar_string

    add  $a0, $v0, $zero
    li   $a1, 59
    jal  anexar_caractere

    add  $a0, $v0, $zero
    add  $a1, $s2, $zero
    jal  anexar_caractere

    add  $a0, $v0, $zero
    li   $a1, 59
    jal  anexar_caractere

    add  $a0, $v0, $zero
    add  $a1, $s1, $zero
    jal  inteiro_para_texto

    add  $a0, $v0, $zero
    li   $a1, 10
    jal  anexar_caractere

    # Se extrato.txt nao termina em '\n', grava a quebra antes do append
    # para nao colar a nova movimentacao na ultima linha.
    la   $a0, arq_extrato
    la   $a1, buf_saida
    jal  ler_arquivo
    beq  $v0, $zero, re_anexar
    la   $t0, buf_saida
    add  $t1, $t0, $v0
    lb   $t2, -1($t1)
    li   $t3, 10
    beq  $t2, $t3, re_anexar
    la   $a0, arq_extrato
    la   $a1, txt_quebra
    li   $a2, 1
    li   $a3, 9
    jal  escrever_arquivo

re_anexar:
    la   $a0, buf_linha
    jal  tamanho_string
    add  $a2, $v0, $zero
    la   $a0, arq_extrato
    la   $a1, buf_linha
    li   $a3, 9                    # anexar
    jal  escrever_arquivo

    lw   $ra, 0($sp)
    lw   $s0, 4($sp)
    lw   $s1, 8($sp)
    lw   $s2, 12($sp)
    addi $sp, $sp, 16
    jr   $ra

# escrever_estado_conta: escreve ";saldo;limite;fatura;emprestimo;chave" na resposta
escrever_estado_conta:
    addi $sp, $sp, -8
    sw   $ra, 0($sp)
    sw   $s0, 4($sp)

    la   $s0, dados_conta

    li   $a0, 59
    jal  resposta_caractere
    lw   $a0, 0($s0)
    jal  resposta_numero

    li   $a0, 59
    jal  resposta_caractere
    lw   $a0, 4($s0)
    jal  resposta_numero

    li   $a0, 59
    jal  resposta_caractere
    lw   $a0, 8($s0)
    jal  resposta_numero

    li   $a0, 59
    jal  resposta_caractere
    lw   $a0, 12($s0)
    jal  resposta_numero

    li   $a0, 59
    jal  resposta_caractere
    lw   $a0, nova_chave
    beq  $a0, $zero, eec_chave_antiga
    jal  resposta_string
    j    eec_fim

eec_chave_antiga:
    lw   $a1, chave_conta
    lw   $t0, fim_chave
    sub  $a2, $t0, $a1
    lw   $a0, ptr_resp
    jal  copiar_bytes
    sb   $zero, 0($v0)
    sw   $v0, ptr_resp

eec_fim:
    lw   $ra, 0($sp)
    lw   $s0, 4($sp)
    addi $sp, $sp, 8
    jr   $ra

# =====================================================================
#  FUNCOES BASICAS: ARQUIVOS, STRINGS, NUMEROS E RESPOSTA
# =====================================================================

# garantir_arquivo(a0 = nome_arquivo)
garantir_arquivo:
    li   $a1, 9
    li   $a2, 0
    li   $v0, 13
    syscall
    slt  $t0, $v0, $zero
    bne  $t0, $zero, ga_fim
    add  $a0, $v0, $zero
    li   $v0, 16
    syscall
ga_fim:
    jr   $ra

# ler_arquivo(a0 = nome_arquivo, a1 = buffer) -> v0 = bytes lidos
ler_arquivo:
    addi $sp, $sp, -8
    sw   $ra, 0($sp)
    sw   $s0, 4($sp)

    add  $s0, $a1, $zero
    li   $v0, 13
    li   $a1, 0
    li   $a2, 0
    syscall
    slt  $t0, $v0, $zero
    bne  $t0, $zero, la_erro

    add  $t0, $v0, $zero           # descritor do arquivo
    li   $v0, 14
    add  $a0, $t0, $zero
    add  $a1, $s0, $zero
    li   $a2, 30000
    syscall
    add  $t1, $v0, $zero           # bytes lidos

    li   $v0, 16
    add  $a0, $t0, $zero
    syscall

    slt  $t0, $t1, $zero
    bne  $t0, $zero, la_erro

    add  $t2, $s0, $t1
    sb   $zero, 0($t2)
    add  $v0, $t1, $zero
    j    la_fim

la_erro:
    sb   $zero, 0($s0)
    li   $v0, 0

la_fim:
    lw   $ra, 0($sp)
    lw   $s0, 4($sp)
    addi $sp, $sp, 8
    jr   $ra

# escrever_arquivo(a0 = nome_arquivo, a1 = buffer, a2 = tamanho, a3 = modo 1/9)
escrever_arquivo:
    add  $t3, $a1, $zero
    add  $t4, $a2, $zero
    add  $a1, $a3, $zero
    li   $a2, 0
    li   $v0, 13
    syscall
    slt  $t0, $v0, $zero
    bne  $t0, $zero, ea_fim

    add  $t0, $v0, $zero
    li   $v0, 15
    add  $a0, $t0, $zero
    add  $a1, $t3, $zero
    add  $a2, $t4, $zero
    syscall

    li   $v0, 16
    add  $a0, $t0, $zero
    syscall
ea_fim:
    jr   $ra

# separar_comando: separa buf_cmd por ';' em ate 8 ponteiros (vet_campos[0..7])
separar_comando:
    la   $t0, buf_cmd
    la   $t1, vet_campos
    la   $t5, txt_vazio
    li   $t3, 0
    li   $t4, 8
sep_iniciar:
    sll  $t2, $t3, 2               # deslocamento = indice * 4
    add  $t2, $t1, $t2
    sw   $t5, 0($t2)
    addi $t3, $t3, 1
    slt  $t2, $t3, $t4
    bne  $t2, $zero, sep_iniciar

    sw   $t0, 0($t1)               # vet_campos[0] = inicio de buf_cmd
    li   $t2, 1                    # proximo indice
sep_laco:
    lb   $t3, 0($t0)
    beq  $t3, $zero, sep_fim

    li   $t4, 59                   # ';'
    beq  $t3, $t4, sep_ponto_virgula
    li   $t4, 10                   # '\n'
    beq  $t3, $t4, sep_terminar
    li   $t4, 13                   # '\r'
    beq  $t3, $t4, sep_terminar

    addi $t0, $t0, 1
    j    sep_laco

sep_ponto_virgula:
    sb   $zero, 0($t0)
    addi $t0, $t0, 1
    li   $t4, 8
    slt  $t3, $t2, $t4
    beq  $t3, $zero, sep_laco
    sll  $t4, $t2, 2
    add  $t4, $t1, $t4
    sw   $t0, 0($t4)
    addi $t2, $t2, 1
    j    sep_laco

sep_terminar:
    sb   $zero, 0($t0)
sep_fim:
    jr   $ra

# obter_argumento(a0 = indice) -> v0 = ponteiro para o argumento
obter_argumento:
    la   $t0, vet_campos
    sll  $t1, $a0, 2               # indice * 4
    add  $t0, $t0, $t1
    lw   $v0, 0($t0)
    jr   $ra

# obter_campo(a0 = linha, a1 = indice) -> v0 = inicio do campo
obter_campo:
oc_laco:
    beq  $a1, $zero, oc_fim
    lb   $t0, 0($a0)
    beq  $t0, $zero, oc_fim
    addi $a0, $a0, 1
    li   $t1, 59
    bne  $t0, $t1, oc_laco
    addi $a1, $a1, -1
    j    oc_laco
oc_fim:
    add  $v0, $a0, $zero
    jr   $ra

# fim_da_linha(a0 = linha) -> v0 = byte logo apos '\n'
fim_da_linha:
fdl_laco:
    lb   $t0, 0($a0)
    beq  $t0, $zero, fdl_fim
    addi $a0, $a0, 1
    li   $t1, 10
    bne  $t0, $t1, fdl_laco
fdl_fim:
    add  $v0, $a0, $zero
    jr   $ra

# fim_campo(a0 = inicio do campo) -> v0 = primeiro byte em {0, '\n', '\r'}
fim_campo:
fc_laco:
    lb   $t0, 0($a0)
    beq  $t0, $zero, fc_fim
    li   $t1, 10
    beq  $t0, $t1, fc_fim
    li   $t1, 13
    beq  $t0, $t1, fc_fim
    addi $a0, $a0, 1
    j    fc_laco
fc_fim:
    add  $v0, $a0, $zero
    jr   $ra

# buscar_conta(a0 = nome) -> v0 = inicio da linha em buf_arquivo (0 se nao achar)
buscar_conta:
    la   $t0, buf_arquivo
bc_linha:
    lb   $t1, 0($t0)
    beq  $t1, $zero, bc_nao_encontrou
    add  $t2, $t0, $zero
    add  $t3, $a0, $zero
bc_comparar:
    lb   $t4, 0($t3)
    lb   $t5, 0($t2)
    beq  $t4, $zero, bc_fim_nome
    bne  $t4, $t5, bc_proxima_linha
    addi $t3, $t3, 1
    addi $t2, $t2, 1
    j    bc_comparar
bc_fim_nome:
    li   $t1, 59
    bne  $t5, $t1, bc_proxima_linha
    add  $v0, $t0, $zero
    jr   $ra
bc_proxima_linha:
    lb   $t1, 0($t0)
    beq  $t1, $zero, bc_nao_encontrou
    addi $t0, $t0, 1
    li   $t2, 10
    bne  $t1, $t2, bc_proxima_linha
    j    bc_linha
bc_nao_encontrou:
    li   $v0, 0
    jr   $ra

# buscar_conta_por_chave(a0 = chave) -> v0 = inicio da linha em buf_arquivo
# (0 se nenhuma conta tiver exatamente essa chave Pix)
buscar_conta_por_chave:
    la   $t0, buf_arquivo
bcp_linha:
    lb   $t1, 0($t0)
    beq  $t1, $zero, bcp_nao_encontrou

    # Avanca ate o campo 7 (chave): sao 7 separadores ';'.
    add  $t2, $t0, $zero
    li   $t3, 7
bcp_campo:
    beq  $t3, $zero, bcp_comparar
    lb   $t1, 0($t2)
    beq  $t1, $zero, bcp_nao_encontrou
    li   $t4, 10
    beq  $t1, $t4, bcp_proxima_linha
    li   $t4, 13
    beq  $t1, $t4, bcp_proxima_linha
    addi $t2, $t2, 1
    li   $t4, 59
    bne  $t1, $t4, bcp_campo
    addi $t3, $t3, -1
    j    bcp_campo

bcp_comparar:
    add  $t4, $a0, $zero           # chave procurada
    add  $t5, $t2, $zero           # chave da conta
bcp_comparar_laco:
    lb   $t6, 0($t4)
    lb   $t7, 0($t5)
    beq  $t6, $zero, bcp_comparar_fim
    bne  $t6, $t7, bcp_proxima_linha
    addi $t4, $t4, 1
    addi $t5, $t5, 1
    j    bcp_comparar_laco
bcp_comparar_fim:
    beq  $t7, $zero, bcp_achou
    li   $t6, 10
    beq  $t7, $t6, bcp_achou
    li   $t6, 13
    beq  $t7, $t6, bcp_achou

bcp_proxima_linha:
    lb   $t1, 0($t0)
    beq  $t1, $zero, bcp_nao_encontrou
    addi $t0, $t0, 1
    li   $t4, 10
    bne  $t1, $t4, bcp_proxima_linha
    j    bcp_linha

bcp_achou:
    add  $v0, $t0, $zero
    jr   $ra
bcp_nao_encontrou:
    li   $v0, 0
    jr   $ra

# copiar_nome_campo(a0 = inicio da linha, a1 = destino) -> v0 = fim em destino
copiar_nome_campo:
cnc_laco:
    lb   $t0, 0($a0)
    beq  $t0, $zero, cnc_fim
    li   $t1, 59
    beq  $t0, $t1, cnc_fim
    sb   $t0, 0($a1)
    addi $a0, $a0, 1
    addi $a1, $a1, 1
    j    cnc_laco
cnc_fim:
    sb   $zero, 0($a1)
    add  $v0, $a1, $zero
    jr   $ra

# campo_igual(a0 = string, a1 = campo terminado em ';') -> v0 = 1 se iguais
campo_igual:
ci_laco:
    lb   $t0, 0($a0)
    lb   $t1, 0($a1)
    beq  $t0, $zero, ci_fim_str
    bne  $t0, $t1, ci_diferente
    addi $a0, $a0, 1
    addi $a1, $a1, 1
    j    ci_laco
ci_fim_str:
    li   $t2, 59
    bne  $t1, $t2, ci_diferente
    li   $v0, 1
    jr   $ra
ci_diferente:
    li   $v0, 0
    jr   $ra

# cpf_valido(a0 = texto) -> v0 = 1 se tem 11 digitos numericos, 0 caso contrario
cpf_valido:
    li   $t0, 0                    # contador de digitos
cpv_laco:
    lb   $t1, 0($a0)
    beq  $t1, $zero, cpv_fim
    li   $t2, 48                   # '0'
    slt  $t3, $t1, $t2
    bne  $t3, $zero, cpv_invalido
    li   $t2, 57                   # '9'
    slt  $t3, $t2, $t1
    bne  $t3, $zero, cpv_invalido
    addi $t0, $t0, 1
    addi $a0, $a0, 1
    j    cpv_laco
cpv_fim:
    li   $t2, 11
    beq  $t0, $t2, cpv_ok
cpv_invalido:
    li   $v0, 0
    jr   $ra
cpv_ok:
    li   $v0, 1
    jr   $ra

# tamanho_string(a0 = string) -> v0 = quantidade de caracteres
tamanho_string:
    li   $v0, 0
ts_laco:
    add  $t0, $a0, $v0
    lb   $t1, 0($t0)
    beq  $t1, $zero, ts_fim
    addi $v0, $v0, 1
    j    ts_laco
ts_fim:
    jr   $ra

# comparar_strings(a0 = str1, a1 = str2) -> v0 = 0 se iguais, 1 se diferentes
comparar_strings:
cs_laco:
    lb   $t0, 0($a0)
    lb   $t1, 0($a1)
    bne  $t0, $t1, cs_diferente
    beq  $t0, $zero, cs_igual
    addi $a0, $a0, 1
    addi $a1, $a1, 1
    j    cs_laco
cs_igual:
    li   $v0, 0
    jr   $ra
cs_diferente:
    li   $v0, 1
    jr   $ra

# copiar_bytes(a0 = destino, a1 = origem, a2 = qtd) -> v0 = destino final
copiar_bytes:
cb_laco:
    slt  $t0, $zero, $a2           # 0 < qtd ?
    beq  $t0, $zero, cb_fim
    lb   $t0, 0($a1)
    sb   $t0, 0($a0)
    addi $a0, $a0, 1
    addi $a1, $a1, 1
    addi $a2, $a2, -1
    j    cb_laco
cb_fim:
    add  $v0, $a0, $zero
    jr   $ra

# anexar_string(a0 = destino, a1 = string) -> v0 = ponteiro no '\0'
anexar_string:
as_laco:
    lb   $t0, 0($a1)
    sb   $t0, 0($a0)
    beq  $t0, $zero, as_fim
    addi $a0, $a0, 1
    addi $a1, $a1, 1
    j    as_laco
as_fim:
    add  $v0, $a0, $zero
    jr   $ra

# anexar_caractere(a0 = destino, a1 = char) -> v0 = destino + 1
anexar_caractere:
    sb   $a1, 0($a0)
    addi $v0, $a0, 1
    sb   $zero, 0($v0)
    jr   $ra

# texto_para_inteiro(a0 = texto) -> v0 = inteiro, v1 = ponteiro apos os digitos
# Multiplica por 10 usando deslocamento (sll) e soma (add): 10*x = 8*x + 2*x
texto_para_inteiro:
    li   $v0, 0
tpi_laco:
    lb   $t0, 0($a0)
    li   $t1, 48                   # '0'
    slt  $t2, $t0, $t1
    bne  $t2, $zero, tpi_fim
    li   $t1, 57                   # '9'
    slt  $t2, $t1, $t0
    bne  $t2, $zero, tpi_fim

    addi $t0, $t0, -48             # digito 0..9
    lw   $t4, limite_mul10         # 214748364 = INT_MAX / 10
    slt  $t5, $t4, $v0             # acumulador > limite ?
    bne  $t5, $zero, tpi_overflow
    bne  $v0, $t4, tpi_multiplicar  # acumulador < limite: seguro
    li   $t5, 7
    slt  $t5, $t5, $t0             # acumulador == limite e digito > 7 ?
    bne  $t5, $zero, tpi_overflow

tpi_multiplicar:
    sll  $t2, $v0, 3               # $t2 = acumulador * 8
    sll  $t3, $v0, 1               # $t3 = acumulador * 2
    add  $v0, $t2, $t3             # $v0 = acumulador * 10
    add  $v0, $v0, $t0             # $v0 = acumulador * 10 + digito

    addi $a0, $a0, 1
    j    tpi_laco
tpi_overflow:
    # Descarta os digitos restantes e devolve 0 (valor fora de 32 bits).
    addi $a0, $a0, 1
tpi_pular:
    lb   $t0, 0($a0)
    li   $t1, 48
    slt  $t2, $t0, $t1
    bne  $t2, $zero, tpi_over_fim
    li   $t1, 57
    slt  $t2, $t1, $t0
    bne  $t2, $zero, tpi_over_fim
    addi $a0, $a0, 1
    j    tpi_pular
tpi_over_fim:
    li   $v0, 0
tpi_fim:
    add  $v1, $a0, $zero
    jr   $ra

# inteiro_para_texto(a0 = destino, a1 = valor >= 0) -> v0 = destino final
# Converte usando subtracoes sucessivas pela tabela pot10 (sem div/mfhi/mflo)
inteiro_para_texto:
    bne  $a1, $zero, ipt_inicio
    li   $t0, 48                   # '0'
    sb   $t0, 0($a0)
    addi $v0, $a0, 1
    sb   $zero, 0($v0)
    jr   $ra

ipt_inicio:
    la   $t0, pot10
    li   $t1, 0                    # flag: ja escreveu o 1o digito significativo?
ipt_proxima_pot:
    lw   $t2, 0($t0)               # potencia de 10 atual
    beq  $t2, $zero, ipt_fim
    li   $t3, 0                    # contador do digito (0..9)
ipt_subtrair:
    slt  $t4, $a1, $t2             # valor < potencia ?
    bne  $t4, $zero, ipt_verificar_digito
    sub  $a1, $a1, $t2
    addi $t3, $t3, 1
    j    ipt_subtrair
ipt_verificar_digito:
    bne  $t3, $zero, ipt_escrever_digito
    beq  $t1, $zero, ipt_avancar   # ignora zeros a esquerda
ipt_escrever_digito:
    li   $t1, 1
    addi $t3, $t3, 48
    sb   $t3, 0($a0)
    addi $a0, $a0, 1
ipt_avancar:
    addi $t0, $t0, 4
    j    ipt_proxima_pot
ipt_fim:
    sb   $zero, 0($a0)
    add  $v0, $a0, $zero
    jr   $ra

# dividir_por_10(a0 = valor >= 0) -> v0 = valor / 10 (sem div/mflo)
dividir_por_10:
    li   $v0, 0
    la   $t0, pot10
    li   $t5, 1                    # para antes da unidade (pot == 1)
d10_laco:
    lw   $t1, 0($t0)
    beq  $t1, $t5, d10_fim
    sll  $t2, $v0, 3
    sll  $t3, $v0, 1
    add  $v0, $t2, $t3             # quociente *= 10
d10_subtrair:
    slt  $t4, $a0, $t1
    bne  $t4, $zero, d10_avancar
    sub  $a0, $a0, $t1
    addi $v0, $v0, 1
    j    d10_subtrair
d10_avancar:
    addi $t0, $t0, 4
    j    d10_laco
d10_fim:
    jr   $ra

# dividir_por_20(a0 = valor >= 0) -> v0 = valor / 20 (sem div/mflo)
dividir_por_20:
    li   $v0, 0
    la   $t0, pot10
    li   $t5, 2                    # para antes de 2 * 1 = 2
d20_laco:
    lw   $t1, 0($t0)
    add  $t1, $t1, $t1             # potencia de 10 * 2 (2000000000 .. 20)
    beq  $t1, $t5, d20_fim
    sll  $t2, $v0, 3
    sll  $t3, $v0, 1
    add  $v0, $t2, $t3             # quociente *= 10
d20_subtrair:
    slt  $t4, $a0, $t1
    bne  $t4, $zero, d20_avancar
    sub  $a0, $a0, $t1
    addi $v0, $v0, 1
    j    d20_subtrair
d20_avancar:
    addi $t0, $t0, 4
    j    d20_laco
d20_fim:
    jr   $ra

# escrever_numero_campo(a0 = destino, a1 = valor) -> escreve "valor;" e devolve v0 = fim
escrever_numero_campo:
    addi $sp, $sp, -4
    sw   $ra, 0($sp)
    jal  inteiro_para_texto
    add  $a0, $v0, $zero
    li   $a1, 59
    jal  anexar_caractere
    lw   $ra, 0($sp)
    addi $sp, $sp, 4
    jr   $ra

# ---- Escrita no buffer de resposta (usa ponteiro global ptr_resp) ----
iniciar_resposta:
    la   $t0, buf_resp
    sw   $t0, ptr_resp
    sb   $zero, 0($t0)
    jr   $ra

resposta_string:
    addi $sp, $sp, -4
    sw   $ra, 0($sp)
    add  $a1, $a0, $zero
    lw   $a0, ptr_resp
    jal  anexar_string
    sw   $v0, ptr_resp
    lw   $ra, 0($sp)
    addi $sp, $sp, 4
    jr   $ra

resposta_numero:
    addi $sp, $sp, -4
    sw   $ra, 0($sp)
    add  $a1, $a0, $zero
    lw   $a0, ptr_resp
    jal  inteiro_para_texto
    sw   $v0, ptr_resp
    lw   $ra, 0($sp)
    addi $sp, $sp, 4
    jr   $ra

resposta_caractere:
    addi $sp, $sp, -4
    sw   $ra, 0($sp)
    add  $a1, $a0, $zero
    lw   $a0, ptr_resp
    jal  anexar_caractere
    sw   $v0, ptr_resp
    lw   $ra, 0($sp)
    addi $sp, $sp, 4
    jr   $ra

resposta_ate_quebra:
    addi $sp, $sp, -8
    sw   $ra, 0($sp)
    sw   $s0, 4($sp)
    add  $s0, $a0, $zero
raq_laco:
    lb   $a0, 0($s0)
    beq  $a0, $zero, raq_fim
    jal  resposta_caractere
    lb   $t0, 0($s0)
    addi $s0, $s0, 1
    li   $t1, 10
    bne  $t0, $t1, raq_laco
raq_fim:
    lw   $ra, 0($sp)
    lw   $s0, 4($sp)
    addi $sp, $sp, 8
    jr   $ra
