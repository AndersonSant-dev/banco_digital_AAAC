# ============================================================
# constantes.inc - constantes do backend
#
# Uso:
#   .include "include/constantes.inc"
#
# O MARS resolve o caminho relativo ao arquivo que faz o include,
# entao este include funciona de qualquer diretorio de execucao.
# ============================================================

# --- syscalls do MARS ---
.eqv SYS_PRINT_INT,   1
.eqv SYS_PRINT_STR,   4
.eqv SYS_READ_INT,    5
.eqv SYS_READ_STR,    8
.eqv SYS_EXIT,        10
.eqv SYS_OPEN,        13
.eqv SYS_READ,        14
.eqv SYS_WRITE,       15
.eqv SYS_CLOSE,       16

# --- flags do open (especificas do MARS) ---
.eqv ABRIR_LEITURA,   0
.eqv ABRIR_ESCRITA,   1
.eqv ABRIR_ANEXAR,    9

# --- protocolo (ver docs/protocolo.md) ---
.eqv SEPARADOR,       124       # '|'
.eqv FIM_LINHA,       10        # '\n'

# --- tamanhos de buffer ---
# Em bytes. Um caractere acentuado (UTF-8) ocupa 2 bytes.
.eqv TAM_BUFFER,      4096
.eqv TAM_NOME,        64
.eqv TAM_CPF,         12
.eqv TAM_SENHA,       32

# --- codigos de erro ---
.eqv ERRO_NAO_ENCONTRADO, 1
.eqv ERRO_SENHA,          2
.eqv ERRO_SALDO,          3
.eqv ERRO_VALOR,          4
.eqv ERRO_COMANDO,        5
.eqv ERRO_CAMPO_VAZIO,    6
.eqv ERRO_OPERACAO,       7
