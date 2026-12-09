# Protocolo de comunicação — interface ↔ backend

A interface (Python/Tkinter) e o backend (Assembly MIPS no MARS) não se chamam
diretamente. Eles conversam por dois arquivos de texto.

| Arquivo | Quem escreve | Quem lê |
|---|---|---|
| `dados/entrada.txt` | Python | MIPS |
| `dados/saida.txt` | MIPS | Python |

## Formato

Uma linha, com campos separados por `|`.

Requisição:

```
COMANDO|arg1|arg2|...
```

Resposta de sucesso:

```
OK|dado1|dado2|...
```

Resposta de erro:

```
ERRO|codigo|mensagem
```

Regras:

- separador: `|` (definido em `backend/include/constantes.inc` como `SEPARADOR`)
- fim de linha: `\n`
- **dinheiro sempre em centavos, inteiro** — `R$ 12,34` vira `1234`
- o `|` é reservado: não pode aparecer dentro de um campo
- texto em **UTF-8**: acentos são aceitos em nomes e descrições
- limites de campo são em **bytes** — um caractere acentuado ocupa 2
- o `|` (0x7C) nunca aparece dentro de um caractere UTF-8, então não colide com acento

## Comandos

### Já aceitos pelo esqueleto

- `INFO` — hoje aceita **sem argumentos** e devolve dados fixos: `OK|1|0`
  (provisório)

### Previstos no plano do grupo

- `CAD` — `nome|senha|cpf` → `OK|numero_conta`
- `LOGIN` — `nome|senha` → `OK|numero_conta`
- `INFO` — **alvo final:** `INFO|numero` → `OK|nome|saldo`
  (substitui a resposta fixa acima quando `conta.asm` existir)
- `DEPOSITO` — `numero|valor` → `OK|novo_saldo`
- `GUARDAR` — `numero|valor` → `OK|novo_saldo`
- `RESGATAR` — `numero|valor` → `OK|novo_saldo`
- `QR` — `numero|valor|chave` → `OK|novo_saldo`
- `CHAVE` — `numero|chave` → `OK`
- `COMPRA` — `numero|valor` → `OK|novo_saldo`
- `FATURA` — `numero` → `OK|valor_fatura`
- `RECARGA` — `numero|operadora|telefone|valor` → `OK|novo_saldo`
- `EMPPEGAR` — `numero|valor` → `OK|novo_saldo`
- `EMPPAGAR` — `numero|valor` → `OK|novo_saldo`
- `EMPRENEG` — `numero` → `OK|novo_valor`
- `LISTAR` — sem argumentos → `OK|linha1|linha2|...`

## Códigos de erro

| Código | Significado |
|---|---|
| `1` | arquivo ou conta não encontrada |
| `2` | senha inválida |
| `3` | saldo insuficiente |
| `4` | valor inválido |
| `5` | comando desconhecido |
| `6` | campo obrigatório vazio |
| `7` | operação não permitida |

## Exemplo

`dados/entrada.txt`:

```
LOGIN|ana|1234
```

`dados/saida.txt`:

```
OK|7
```

## Quem valida o quê

| Camada | Valida |
|---|---|
| Interface (Python) | campos vazios, formato de número, confirmação do usuário |
| Backend (MIPS) | existência da conta, senha, saldo, regra da operação |

O backend **nunca** confia na interface: mesmo que o Python mande algo inválido,
o MIPS precisa responder `ERRO` em vez de gravar lixo em `contas.txt`.
