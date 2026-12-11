# ============================================================
# operacoes_emprestimo.asm - emprestimo
#
# Responsabilidade:
#   pegar, pagar e renegociar emprestimo. Aritmetica sempre com
#   inteiros (centavos); percentual de juros aplicado por multiplicacao
#   e divisao inteira, com o cuidado de arredondar para cima.
#
# Convencao comum a todos os tratadores:
#   entrada: $a0 = tabela de ponteiros para os campos
#            $a1 = quantidade de campos recebidos
#            $a2 = buffer de resposta
#   saida:   $v0 = tamanho da resposta montada
#
# Funcoes previstas (contrato):
#
#   tratar_emprestimo_pegar       EMPPEGAR|numero|valor
#     valida:  conta existe, valor > 0, nao ha emprestimo em aberto
#     efeito:  credita o valor no saldo e registra a divida
#     resposta: OK|novo_saldo
#     erros:   1 conta, 4 valor, 7 emprestimo ja ativo
#
#   tratar_emprestimo_pagar       EMPPAGAR|numero|valor
#     valida:  existe divida e saldo suficiente
#     efeito:  debita do saldo e reduz a divida
#     resposta: OK|novo_saldo
#     erros:   1 conta, 3 saldo, 4 valor, 7 sem emprestimo
#
#   tratar_emprestimo_renegociar  EMPRENEG|numero
#     efeito:  aplica o juros sobre o saldo devedor
#     resposta: OK|novo_valor
#     erros:   1 conta, 7 sem emprestimo
#
# Decisao pendente:
#   taxa e periodicidade dos juros ainda em aberto em
#   docs/decisoes.md. A funcao de calculo deve ficar isolada para
#   permitir trocar a taxa sem mexer no resto do modulo.
#
# Estado que manipula:
#   divida do emprestimo na conta (campo a definir em contas.txt)
#   extrato, via extrato.asm
#
# Nao faz:
#   - nao decide limite de credito
#   - nao formata moeda para a tela
#
# Status: nao implementado. Este arquivo e apenas o contrato do modulo.
# ============================================================
