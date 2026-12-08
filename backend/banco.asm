# ============================================================
# banco.asm - backend do Banco Digital AAAC
# Alvo: MIPS 32 bits, MARS 4.5
#
# Fluxo de uma operacao:
#   1. le   dados/comando.txt
#   2. separa os campos por ';'
#   3. despacha para a operacao
#   4. grava dados/resposta.txt
#
# Contrato completo: docs/protocolo.md
# Executar sempre a partir da RAIZ do projeto (cwd = raiz),
# porque os caminhos de dados/ sao relativos a ela.
#
# Estado atual: esqueleto.
#   - leitura e escrita de arquivo: pronto
#   - despacho: provisorio, so reconhece INFO
#   - proximo passo (Etapa 1): tabela de despacho de verdade
# ============================================================

.include "include/constantes.inc"
.include "include/macros.inc"

.data
    arq_comando:   .asciiz "dados/comando.txt"
    arq_resposta:  .asciiz "dados/resposta.txt"

    # respostas provisorias do esqueleto
    resp_info:     .asciiz "OK;1;0\n"
    resp_erro_cmd: .asciiz "ERRO;5;comando desconhecido\n"
    resp_erro_arq: .asciiz "ERRO;1;comando.txt nao encontrado\n"

    cmd_info:      .asciiz "INFO"

    buf_comando:   .space TAM_BUFFER

.text
.globl programa_principal

# ------------------------------------------------------------
# programa_principal - ponto de entrada
# ------------------------------------------------------------
programa_principal:
    jal ler_comando           # $s1 = bytes lidos (-1 se falhou)
    jal despachar_operacao    # $s2 = endereco da resposta
    jal gravar_resposta
    jal encerrar_programa

# ------------------------------------------------------------
# ler_comando - abre dados/comando.txt e le para buf_comando
# saida: $s1 = bytes lidos, ou -1 se nao conseguiu abrir
# ------------------------------------------------------------
ler_comando:
    li   $v0, SYS_OPEN
    la   $a0, arq_comando
    li   $a1, ABRIR_LEITURA
    li   $a2, 0
    syscall
    bltz $v0, ler_falhou
    move $s0, $v0

    li   $v0, SYS_READ
    move $a0, $s0
    la   $a1, buf_comando
    li   $a2, TAM_BUFFER
    syscall
    move $s1, $v0

    li   $v0, SYS_CLOSE
    move $a0, $s0
    syscall

    # termina a string com '\0'
    la   $t0, buf_comando
    addu $t0, $t0, $s1
    sb   $zero, 0($t0)
    jr   $ra

ler_falhou:
    li   $s1, -1
    jr   $ra

# ------------------------------------------------------------
# despachar_operacao - decide qual operacao executar
# entrada: buf_comando, $s1
# saida:   $s2 = endereco da resposta
#
# TODO: trocar por tabela de despacho (Etapa 1 do plano)
# ------------------------------------------------------------
despachar_operacao:
    bltz $s1, despachar_arquivo   # -1 = falha ao abrir
    beqz $s1, despachar_erro      # 0  = arquivo vazio

    la   $t0, buf_comando
    la   $t1, cmd_info
    li   $t2, 4
comparar_info:
    beqz $t2, despachar_info
    lb   $t3, 0($t0)
    lb   $t4, 0($t1)
    bne  $t3, $t4, despachar_erro
    addiu $t0, $t0, 1
    addiu $t1, $t1, 1
    addiu $t2, $t2, -1
    j    comparar_info

despachar_info:
    la   $s2, resp_info
    jr   $ra

despachar_erro:
    la   $s2, resp_erro_cmd
    jr   $ra

despachar_arquivo:
    la   $s2, resp_erro_arq
    jr   $ra

# ------------------------------------------------------------
# gravar_resposta - grava $s2 em dados/resposta.txt
# ------------------------------------------------------------
gravar_resposta:
    addiu $sp, $sp, -4
    sw    $ra, 0($sp)

    li   $v0, SYS_OPEN
    la   $a0, arq_resposta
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

# ------------------------------------------------------------
# encerrar_programa
# ------------------------------------------------------------
encerrar_programa:
    li   $v0, SYS_EXIT
    syscall
