# ============================================================
# operacoes_conta.asm - comandos de conta
#
# Responsabilidade:
#   cadastro, login, consulta, deposito e listagem. Cada funcao
#   recebe os campos ja separados por texto.asm, valida a entrada,
#   chama conta.asm/extrato.asm e monta a resposta com resposta.asm.
#
# Convencao comum a todos os tratadores:
#   entrada: $a0 = tabela de ponteiros para os campos
#            $a1 = quantidade de campos recebidos
#            $a2 = buffer de resposta
#   saida:   $v0 = tamanho da resposta montada
#   efeito:  escreve OK|... ou ERRO|codigo|mensagem no buffer
#
# Funcoes previstas (contrato):
#
#   tratar_cadastro        CAD|nome|senha|cpf
#     valida:  tres campos nao vazios, cpf com 11 digitos,
#              nome ainda nao cadastrado
#     efeito:  cria conta nova, grava em contas.txt
#     resposta: OK|numero_conta
#     erros:   6 campo vazio, 4 valor invalido, 7 ja existe
#
#   tratar_login           LOGIN|nome|senha
#     valida:  nome existe e a senha confere
#     resposta: OK|numero_conta
#     erros:   1 conta nao encontrada, 2 senha invalida
#
#   tratar_info            INFO|numero
#     valida:  conta existe
#     resposta: OK|nome|saldo
#     erros:   1 conta nao encontrada
#
#   tratar_deposito        DEPOSITO|numero|valor
#     valida:  conta existe, valor inteiro maior que zero
#     efeito:  soma ao saldo, salva conta, grava extrato
#     resposta: OK|novo_saldo
#     erros:   1 conta nao encontrada, 4 valor invalido
#
#   tratar_listar          LISTAR
#     nota:    comando administrativo; sem essa restricao no plano
#              atual, a lista e livre
#     resposta: OK|numero|nome|saldo para cada conta, um campo por
#              conta (ou varias linhas, a definir na Etapa 5)
#
# Chamadas externas:
#   texto.asm   -> separar_campos_do_comando, converter_*
#   conta.asm   -> procurar_conta, carregar_conta, salvar_conta
#   extrato.asm -> adicionar_extrato
#   resposta.asm-> iniciar_resposta, adicionar_campo, adicionar_erro
#
# Nao faz:
#   - nao abre arquivo direto (arquivo.asm)
#   - nao formata valores para reais (frontend)
#
# Status: nao implementado. Este arquivo e apenas o contrato do modulo.
# ============================================================
