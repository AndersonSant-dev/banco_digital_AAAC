# ============================================================
# resposta.asm - montagem da linha de resposta
#
# Responsabilidade:
#   unico lugar que conhece o formato de saida (docs/protocolo.md):
#   prefixo OK ou ERRO, separador '|' e quebra de linha final.
#   As operacoes apenas entregam os dados; a formatacao fica aqui.
#
# Funcoes previstas (contrato):
#
#   iniciar_resposta
#     entrada: $a0 = buffer de resposta
#     saida:   $a1 = tamanho atual (0)
#     efeito:  escreve '\0' na primeira posicao
#
#   adicionar_campo
#     entrada: $a0 = buffer, $a1 = tamanho atual, $a2 = texto
#     saida:   $a1 = novo tamanho
#     efeito:  acrescenta SEPARADOR + texto ao final
#
#   adicionar_inteiro
#     entrada: $a0 = buffer, $a1 = tamanho atual, $a2 = valor
#     saida:   $a1 = novo tamanho
#     efeito:  converte o inteiro e acrescenta como campo
#
#   adicionar_erro
#     entrada: $a0 = buffer, $a1 = codigo, $a2 = mensagem
#     saida:   $v0 = tamanho final
#     efeito:  monta exatamente "ERRO|codigo|mensagem"
#
#   finalizar_resposta
#     entrada: $a0 = buffer, $a1 = tamanho atual
#     saida:   $v0 = tamanho final, ja com '\n' no fim
#
# Regra de ouro:
#   nenhuma operacao escreve texto de resposta na mao. Se o formato
#   mudar, muda-se este arquivo apenas.
#
# Nao faz:
#   - nao grava em dados/saida.txt (isso e arquivo.asm)
#   - nao decide o conteudo (isso e operacoes_*.asm)
#
# Situacao atual:
#   as respostas provisorias de principal.asm sao strings prontas
#   (resp_info, resp_erro_cmd...). Devem ser substituidas por chamadas
#   a este modulo quando o despacho de verdade existir.
#
# Status: nao implementado. Este arquivo e apenas o contrato do modulo.
# ============================================================
