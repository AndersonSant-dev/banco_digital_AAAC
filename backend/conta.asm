# ============================================================
# conta.asm - registro de conta e persistencia em contas.txt
#
# Responsabilidade:
#   localizar, carregar e salvar uma conta. Concentra o conhecimento
#   do formato de dados/contas.txt. Nenhum outro modulo deve saber
#   em que posicao do arquivo cada campo fica.
#
# Funcoes previstas (contrato):
#
#   procurar_conta
#     entrada: $a0 = numero da conta
#     saida:   $v0 = ponteiro para o inicio do registro no buffer
#              $v1 = 0 encontrada, 1 nao encontrada
#     nota:    busca sequencial, comparando o campo numero
#
#   carregar_conta
#     entrada: $a0 = numero da conta, $a1 = endereco da struct
#     saida:   $v0 = 0 ok, 1 nao encontrada, 2 arquivo ilegivel
#     efeito:  preenche numero, nome, senha, cpf e saldo
#
#   salvar_conta
#     entrada: $a0 = endereco da struct
#     saida:   $v0 = 0 ok, -1 erro de escrita
#     efeito:  reescreve contas.txt inteiro com o registro atualizado
#     nota:    a conta nova entra no fim; nao ha exclusao no plano
#
#   escrever_estado_da_conta
#     entrada: $a0 = struct, $a1 = buffer de resposta
#     saida:   $v0 = tamanho escrito
#     efeito:  acrescenta nome e saldo (usado pelo INFO)
#
# Estado que manipula:
#   dados/contas.txt
#
# Nao faz:
#   - nao valida senha nem saldo (quem valida e operacoes_*.asm)
#   - nao grava extrato (isso e extrato.asm)
#
# Decisao pendente:
#   formato de contas.txt ainda em aberto em docs/decisoes.md:
#   largura fixa por campo ou campos separados por '|'.
#   A escolha muda o custo de procurar_conta e salvar_conta.
#
# Status: nao implementado. Este arquivo e apenas o contrato do modulo.
# ============================================================
