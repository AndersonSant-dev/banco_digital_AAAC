# Testes do backend

Cada caso fica em `testes/casos/<nome_do_caso>/` com dois arquivos:

| Arquivo | Conteúdo |
|---|---|
| `entrada.txt` | o comando enviado (ex.: `INFO`) |
| `esperado.txt` | a resposta esperada (ex.: `OK\|1\|0`) |

## Como rodar

Na raiz do projeto:

```powershell
.\scripts\testar.ps1
```

Para cada caso, o script:

1. copia `entrada.txt` para `dados/entrada.txt`
2. executa o MARS sem janela
3. compara `dados/saida.txt` com `esperado.txt`

## Convenção de nome

`<comando>_<situacao>`

- `info_ok`
- `info_conta_inexistente`
- `login_senha_invalida`
- `deposito_ok`
- `deposito_valor_invalido`
- `comando_desconhecido`

## Casos existentes

| Caso | Verifica |
|---|---|
| `info_ok` | comando válido responde `OK\|1\|0` |
| `comando_desconhecido` | comando inválido responde `ERRO\|5\|...` |

Ao implementar uma operação nova, crie o caso de sucesso **e** pelo menos um de
erro. É o que prova que a validação existe.
