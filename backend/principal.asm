# ============================================================
# principal.asm - backend do Banco Digital AAAC
# Alvo: MIPS 32 bits, MARS 4.5
#
# Fluxo de uma operacao:
#   1. le   dados/entrada.txt
#   2. descarta \r, \n e espacos do fim
#   3. despacha para a operacao
#   4. grava dados/saida.txt
#
# Contrato completo: docs/protocolo.md
# Executar sempre a partir da RAIZ do projeto (cwd = raiz),
# porque os caminhos de dados/ sao relativos a ela.
#
# Estado atual: esqueleto.
#   - leitura e escrita de arquivo: pronto
#   - despacho: provisorio, so reconhece INFO (comparacao exata)
#   - proximo passo (Etapa 1): separar campos por '|' e tabela de despacho
#
# Modulos do backend (cada um descreve o proprio contrato):
#
#   principal.asm                entrada, listas e despacho   <- este arquivo
#   arquivo.asm                  abrir/ler/gravar/anexar arquivos
#   texto.asm                    medir, comparar, separar campos, converter
#   resposta.asm                 monta OK|... e ERRO|codigo|mensagem
#   conta.asm                    procurar, carregar e salvar conta
#   extrato.asm                  registrar e ler movimentacoes
#   operacoes_conta.asm          CAD, LOGIN, INFO, DEPOSITO, LISTAR
#   operacoes_financeiras.asm    GUARDAR, RESGATAR, QR, CHAVE, COMPRA,
#                                FATURA, RECARGA
#   operacoes_emprestimo.asm     EMPPEGAR, EMPPAGAR, EMPRENEG
#
# Apenas este arquivo esta implementado. Os demais sao contratos
# (somente comentarios) e entram no build sem alterar o comportamento.
# Constantes e macros de include/ valem para todos, porque o MARS monta
# os arquivos como um programa unico. Ordem de montagem: este arquivo
# primeiro (define main e faz os .include).
# ============================================================

.include "include/constantes.inc"
.include "include/macros.inc"

.data
    arq_entrada:     .asciiz "dados/entrada.txt"
    arq_saida:       .asciiz "dados/saida.txt"

    # respostas provisorias do esqueleto
    resp_info:       .asciiz "OK|1|0\n"
    resp_erro_cmd:   .asciiz "ERRO|5|comando desconhecido\n"
    resp_erro_vazio: .asciiz "ERRO|6|comando vazio\n"
    resp_erro_arq:   .asciiz "ERRO|1|entrada.txt nao encontrado\n"

    cmd_info:        .asciiz "INFO"

    buf_entrada:     .space TAM_BUFFER

.text
.globl main
.globl programa_principal

# ------------------------------------------------------------
# main - ponto de entrada
#
# O MARS comeca a execucao no label global "main". Sem ele,
# comeca na primeira instrucao de .text, o que quebra se
# alguem inserir uma funcao antes do ponto de entrada.
# "programa_principal" e mantido como alias por causa do
# nome usado em docs/plano.md.
# ------------------------------------------------------------
main:
programa_principal:
    jal  ler_comando           # $s1 = bytes uteis (-1 se falhou)
    jal  despachar_operacao    # $s2 = endereco da resposta
    jal  gravar_resposta
    encerrar

# ------------------------------------------------------------
# ler_comando - abre dados/entrada.txt e le para buf_entrada
#
# saida: $s1 = bytes uteis ja sem \r, \n e espacos no fim
#              0  = arquivo vazio
#              -1 = falha ao abrir ou ler
# ------------------------------------------------------------
ler_comando:
    li   $v0, SYS_OPEN
    la   $a0, arq_entrada
    li   $a1, ABRIR_LEITURA
    li   $a2, 0
    syscall
    bltz $v0, ler_falhou
    move $s0, $v0

    li   $v0, SYS_READ
    move $a0, $s0
    la   $a1, buf_entrada
    li   $a2, TAM_BUFFER
    syscall
    move $s1, $v0
    bltz $s1, ler_fecha_erro

    li   $v0, SYS_CLOSE
    move $a0, $s0
    syscall

    # reserva 1 byte para o '\0': no maximo TAM_BUFFER-1 bytes
    li   $t0, TAM_BUFFER
    addiu $t0, $t0, -1
    blt  $s1, $t0, ler_terminar
    move $s1, $t0

ler_terminar:
    la   $t0, buf_entrada
    addu $t0, $t0, $s1
    sb   $zero, 0($t0)         # termina a string

    # remove \n, \r e espacos do fim: o arquivo pode ter sido
    # gravado no Windows (CRLF) ou no macOS/Linux (LF)
    #
    # so estes tres bytes sao removidos (10, 13, 32). Bytes de
    # UTF-8 sao >= 128, entao acento no fim do texto nunca e
    # cortado por engano.
ler_limpar:
    beqz $s1, ler_fim
    addiu $t1, $t0, -1
    lb   $t2, 0($t1)
    li   $t3, FIM_LINHA
    beq  $t2, $t3, ler_apagar
    li   $t3, 13               # '\r'
    beq  $t2, $t3, ler_apagar
    li   $t3, 32               # ' '
    beq  $t2, $t3, ler_apagar
    j    ler_fim

ler_apagar:
    sb   $zero, 0($t1)
    addiu $s1, $s1, -1
    addiu $t0, $t0, -1
    j    ler_limpar

ler_fim:
    jr   $ra

ler_fecha_erro:
    li   $v0, SYS_CLOSE
    move $a0, $s0
    syscall
    li   $s1, -1
    jr   $ra

ler_falhou:
    li   $s1, -1
    jr   $ra

# ------------------------------------------------------------
# despachar_operacao - decide qual operacao executar
#
# entrada: buf_entrada (ja sem \r e \n), $s1
# saida:   $s2 = endereco da resposta
#
# A comparacao exige que o comando termine onde "INFO" termina:
# "INFOX" e recusado. Sem isso, qualquer prefixo passava.
#
# TODO: trocar por separacao de campos e tabela de despacho
#       (Etapa 1 do plano)
# ------------------------------------------------------------
despachar_operacao:
    bltz $s1, despachar_arquivo    # -1 = falha de arquivo
    beqz $s1, despachar_vazio      #  0 = arquivo vazio

    la   $t0, buf_entrada
    la   $t1, cmd_info
comparar_info:
    lb   $t3, 0($t0)
    lb   $t4, 0($t1)
    beqz $t4, comparar_fim         # fim do comando esperado
    bne  $t3, $t4, despachar_erro
    addiu $t0, $t0, 1
    addiu $t1, $t1, 1
    j    comparar_info

comparar_fim:
    bnez $t3, despachar_erro       # sobrou texto depois do comando
    la   $s2, resp_info
    jr   $ra

despachar_vazio:
    la   $s2, resp_erro_vazio
    jr   $ra

despachar_erro:
    la   $s2, resp_erro_cmd
    jr   $ra

despachar_arquivo:
    la   $s2, resp_erro_arq
    jr   $ra

# ------------------------------------------------------------
# gravar_resposta - grava $s2 em dados/saida.txt
# ------------------------------------------------------------
gravar_resposta:
    addiu $sp, $sp, -4
    sw    $ra, 0($sp)

    li   $v0, SYS_OPEN
    la   $a0, arq_saida
    li   $a1, ABRIR_ESCRITA
    li   $a2, 0
    syscall
    bltz $v0, gravar_fim
    move $s3, $v0

    move $a0, $s2
    jal  tamanho_string
    move $a2, $v0

    li   $v0, SYS_WRITE
    move $a0, $s3
    move $a1, $s2
    syscall

    li   $v0, SYS_CLOSE
    move $a0, $s3
    syscall

gravar_fim:
    lw    $ra, 0($sp)
    addiu $sp, $sp, 4
    jr    $ra

# ------------------------------------------------------------
# tamanho_string - $a0 = endereco, $v0 = tamanho
# ------------------------------------------------------------
tamanho_string:
    move $v0, $zero
tamanho_loop:
    lb   $t0, 0($a0)
    beqz $t0, tamanho_fim
    addiu $a0, $a0, 1
    addiu $v0, $v0, 1
    j    tamanho_loop
tamanho_fim:
    jr   $ra
