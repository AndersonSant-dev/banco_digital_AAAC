# ============================================================
# texto.asm - strings e numeros
#
# Responsabilidade:
#   utilitarios puros de texto: medir, comparar, copiar, separar
#   campos e converter entre texto e inteiro. Nao toca em arquivo
#   nem em regra de negocio.
#
# Funcoes previstas (contrato):
#
#   tamanho_string
#     entrada: $a0 = endereco
#     saida:   $v0 = quantidade de bytes ate o '\0'
#     nota:    hoje existe em principal.asm; deve migrar para ca
#
#   comparar_string
#     entrada: $a0, $a1 = duas strings terminadas em '\0'
#     saida:   $v0 = 0 se iguais, 1 se diferentes
#     nota:    comparacao exata, byte a byte, sem ignorar caixa
#
#   copiar_string
#     entrada: $a0 = origem, $a1 = destino, $a2 = limite do destino
#     saida:   $v0 = bytes copiados (sempre termina com '\0')
#
#   separar_campos_do_comando
#     entrada: $a0 = buffer da linha (ex.: "DEPOSITO|7|5000")
#              $a1 = tabela de ponteiros (4 bytes por campo)
#              $a2 = numero maximo de campos
#     saida:   $v0 = quantidade de campos encontrados
#     efeito:  troca cada SEPARADOR por '\0' e guarda o inicio de
#              cada campo em $a1. Campo vazio conta e e sinalizado.
#
#   converter_texto_para_inteiro
#     entrada: $a0 = string de digitos
#     saida:   $v0 = valor inteiro
#              $v1 = 0 ok, 1 contem caractere invalido, 2 vazio
#     nota:    valores de dinheiro sao sempre em centavos
#
#   converter_inteiro_para_texto
#     entrada: $a0 = valor inteiro, $a1 = buffer de destino
#     saida:   $v0 = quantidade de caracteres escritos
#     nota:    usado para montar respostas e linhas de contas.txt
#
# Nao faz:
#   - nao le nem grava arquivo (isso e arquivo.asm)
#   - nao decide se um comando existe (isso e principal.asm)
#
# Ordem sugerida:
#   1. tamanho_string   2. comparar   3. converter inteiro<->texto
#   4. separar_campos_do_comando
#
# Status: nao implementado. Este arquivo e apenas o contrato do modulo.
# ============================================================
