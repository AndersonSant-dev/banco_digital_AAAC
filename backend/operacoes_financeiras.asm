# ============================================================
# operacoes_financeiras.asm - caixinha, pix, cartao e recarga
#
# Responsabilidade:
#   comandos que movimentam dinheiro entre o saldo e um destino.
#   Todos conferem saldo antes de debitar e registram extrato.
#
# Convencao comum a todos os tratadores:
#   entrada: $a0 = tabela de ponteiros para os campos
#            $a1 = quantidade de campos recebidos
#            $a2 = buffer de resposta
#   saida:   $v0 = tamanho da resposta montada
#
# Funcoes previstas (contrato):
#
#   tratar_guardar         GUARDAR|numero|valor
#     efeito:  debita do saldo e soma na caixinha turbo
#     resposta: OK|novo_saldo
#     erros:   1 conta, 3 saldo insuficiente, 4 valor invalido
#
#   tratar_resgatar        RESGATAR|numero|valor
#     efeito:  debita da caixinha e devolve ao saldo
#     resposta: OK|novo_saldo
#     erros:   1 conta, 3 saldo da caixinha insuficiente
#
#   tratar_qr              QR|numero|valor|chave
#     efeito:  paga uma conta via chave pix
#     validacao minima: chave nao vazia
#     resposta: OK|novo_saldo
#     erros:   1 conta ou chave, 3 saldo, 4 valor, 6 chave vazia
#
#   tratar_chave           CHAVE|numero|chave
#     efeito:  cadastra a chave pix da conta
#     resposta: OK
#     erros:   1 conta, 4 chave invalida, 6 chave vazia
#
#   tratar_compra          COMPRA|numero|valor
#     efeito:  lanca compra no cartao e reduz o limite disponivel
#     resposta: OK|novo_saldo
#     erros:   1 conta, 3 limite insuficiente, 4 valor invalido
#     pendente: limite fixo ou proporcional (docs/decisoes.md)
#
#   tratar_fatura          FATURA|numero
#     efeito:  soma as compras do ciclo e devolve o total
#     resposta: OK|valor_fatura
#     erros:   1 conta
#
#   tratar_recarga         RECARGA|numero|operadora|telefone|valor
#     efeito:  debita do saldo
#     validacao: operadora e telefone nao vazios
#     resposta: OK|novo_saldo
#     erros:   1 conta, 3 saldo, 4 valor, 6 campo vazio
#
# Regra comum:
#   valor chega em centavos, inteiro. Nunca usar ponto flutuante.
#   Toda operacao que altera saldo deve gravar contas.txt e o extrato
#   antes de responder OK.
#
# Chamadas externas:
#   texto.asm, conta.asm, extrato.asm, resposta.asm
#
# Status: nao implementado. Este arquivo e apenas o contrato do modulo.
# ============================================================
