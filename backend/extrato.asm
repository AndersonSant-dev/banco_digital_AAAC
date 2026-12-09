# ============================================================
# extrato.asm - historico de movimentacoes
#
# Responsabilidade:
#   registrar e ler movimentacoes em dados/extrato.txt, sempre em
#   modo append. O extrato nunca e reescrito, so cresce.
#
# Funcoes previstas (contrato):
#
#   adicionar_extrato
#     entrada: $a0 = numero da conta
#              $a1 = tipo (texto curto: PIX, DEPOSITO, COMPRA...)
#              $a2 = valor em centavos (pode ser negativo)
#              $a3 = descricao em texto
#     saida:   $v0 = 0 ok, -1 erro
#     efeito:  acrescenta uma linha em extrato.txt
#     nota:    a descricao nao pode conter '|' nem '\n'; sanitizar
#              antes de gravar, senao a linha quebra na leitura
#
#   ler_extrato
#     entrada: $a0 = numero da conta, $a1 = buffer, $a2 = tamanho
#     saida:   $v0 = quantidade de linhas encontradas, -1 erro
#     efeito:  copia para o buffer apenas as linhas daquela conta
#     nota:    usado pelo comando LISTAR / tela de extrato
#
# Formato da linha (proposta, alinhada ao protocolo):
#   numero|tipo|valor|descricao\n
#
# Estado que manipula:
#   dados/extrato.txt
#
# Nao faz:
#   - nao calcula saldo (o saldo fica em contas.txt)
#   - nao formata valores para a tela (isso e frontend)
#
# Status: nao implementado. Este arquivo e apenas o contrato do modulo.
# ============================================================
