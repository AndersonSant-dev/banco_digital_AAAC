# ============================================================
# arquivo.asm - acesso aos arquivos de dados
#
# Responsabilidade:
#   unico lugar do backend que abre, le e grava arquivos em dados/.
#   nenhum outro modulo deve chamar as syscalls 13 a 16 direto.
#
# Funcoes previstas (contrato):
#
#   abrir_arquivo
#     entrada: $a0 = endereco do nome do arquivo
#              $a1 = flag (ABRIR_LEITURA, ABRIR_ESCRITA, ABRIR_ANEXAR)
#     saida:   $v0 = descritor, ou -1 em erro
#
#   fechar_arquivo
#     entrada: $a0 = descritor
#     saida:   $v0 = 0 ok, -1 erro
#
#   ler_arquivo
#     entrada: $a0 = nome, $a1 = buffer, $a2 = tamanho do buffer
#     saida:   $v0 = bytes lidos (-1 erro)
#              termina o buffer com '\0' e descarta CR/LF do fim
#
#   escrever_arquivo
#     entrada: $a0 = nome, $a1 = buffer, $a2 = quantidade de bytes
#     saida:   $v0 = 0 ok, -1 erro
#     efeito:  sobrescreve o conteudo do arquivo
#
#   anexar_arquivo
#     entrada: $a0 = nome, $a1 = buffer, $a2 = quantidade de bytes
#     saida:   $v0 = 0 ok, -1 erro
#     efeito:  acrescenta no fim (usado pelo extrato)
#
# Estado que manipula:
#   dados/entrada.txt, dados/saida.txt, dados/contas.txt, dados/extrato.txt
#
# Nao faz:
#   - nao interpreta o conteudo (quem separa campos e texto.asm)
#   - nao valida regra de negocio (quem valida e operacoes_*.asm)
#
# Situacao atual:
#   a leitura de entrada.txt e a escrita de saida.txt existem embutidas em
#   principal.asm (ler_comando e gravar_resposta). Devem migrar para ca na
#   Etapa 2, junto com contas.txt e extrato.txt.
#
# Ordem sugerida:
#   1. abrir/fechar   2. ler   3. escrever   4. anexar
#
# Status: nao implementado. Este arquivo e apenas o contrato do modulo.
# ============================================================
