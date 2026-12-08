# ============================================================
# macros.inc - macros reutilizaveis do backend
#
# Requer constantes.inc incluido ANTES deste arquivo:
#   .include "include/constantes.inc"
#   .include "include/macros.inc"
# ============================================================

# Imprime no console do MARS a string indicada.
# Uso: imprimir_string msg_bem_vindo
.macro imprimir_string (%rotulo)
    li $v0, SYS_PRINT_STR
    la $a0, %rotulo
    syscall
.end_macro

# Encerra o programa.
# Uso: encerrar
.macro encerrar
    li $v0, SYS_EXIT
    syscall
.end_macro
