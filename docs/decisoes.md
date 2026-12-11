# Registro de decisões

Decisões técnicas do projeto, com data e motivo. Atualizar sempre que uma
decisão for tomada ou revista.

| Data | Decisão | Motivo |
|---|---|---|
| 05-12-2026 | Separador `;` (ponto e vírgula) — **revisto** | plano original do grupo e convenção de CSV pt-BR; descartado em 09-12-2026 |
| 07-12-2026 | Pastas `backend/` e `frontend/` | separa claramente as duas tecnologias do projeto |
| 07-12-2026 | Um `banco.asm` principal | segue o plano do grupo; `include/` só para constantes e macros |
| 07-12-2026 | Comunicação por arquivo (`entrada.txt` / `saida.txt`) | o MARS não expõe API para o Python; validado na prática |
| 08-12-2026 | `backend/include/` com `.include` | testado no MARS 4.5; o caminho é relativo ao arquivo |
| 08-12-2026 | Separador pipe — **revisto** | protótipo usava pipe; desfeito em favor de `;` por compatibilidade com planilha |
| 08-12-2026 | Dinheiro em centavos, inteiro | evita erro de ponto flutuante e simplifica o Assembly |
| 08-12-2026 | MARS executado sem janela (`nc`) | evita uma janela Java piscando na interface |
| 08-12-2026 | `dados/` fora do Git | são arquivos de execução, não código |
| 08-12-2026 | Erros com código numérico | permite a interface tratar cada caso sem comparar texto |
| 09-12-2026 | Separador pipe (`\|`) — **definitivo** | `;` pode aparecer em nome ou descrição digitados pelo usuário e quebrar a leitura; o pipe não aparece em texto livre |
| 09-12-2026 | Arquivo principal: `principal.asm` | espelha `frontend/principal.py` e segue o padrão dos demais módulos, nomeados por responsabilidade |
| 09-12-2026 | Interface Tkinter implementada já na branch de estrutura | deixa a janela abrindo e prova a comunicação com o MARS antes da Etapa 2 |
| 09-12-2026 | Prévia com dados fictícios nas telas de conta e admin | permite revisar o layout enquanto `CAD`, `LOGIN` e `LISTAR` não existem; a própria tela avisa que os dados são exemplo |
| 09-12-2026 | `converter_dinheiro` aceita vírgula ou ponto | quem digita pode usar `12,34` ou `12.34`; três dígitos depois do ponto são lidos como milhar |
| 09-12-2026 | Texto em UTF-8, com acentos | nomes brasileiros precisam de acento; o `\|` (0x7C) não colide com UTF-8 e o backend só compara comandos ASCII |
| 09-12-2026 | Mensagens de erro acentuadas na interface | o `.asm` continua em ASCII; `telas.py` traduz o código do protocolo para a frase exibida |

## Decisões em aberto

| Tema | O que falta decidir |
|---|---|
| Formato de `contas.txt` | largura fixa por campo ou separado por `\|` |
| Formato de `extrato.txt` | uma linha por movimentação (append) |
| Número da conta | sequencial, CPF ou gerado |
| Limite do cartão | valor fixo ou proporcional à renda |
| Juros do empréstimo | taxa e periodicidade |

## Como registrar uma nova decisão

Adicione uma linha na tabela com a data, o que foi decidido e o motivo. Se a
decisão substituir outra, não apague a antiga: marque como revista.
