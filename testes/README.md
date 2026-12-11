# Testes

Duas camadas:

| Pasta | O que testa |
|---|---|
| `testes/casos/` | comandos completos, montando o backend no MARS |
| `testes/python/` | funções da ponte e integração real com o MARS |

## Casos do backend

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
| `acento_na_entrada` | `CAD\|João da Silva\|...` chega em UTF-8 e é tratado como comando desconhecido (`ERRO\|5`) |

Ao implementar uma operação nova, crie o caso de sucesso **e** pelo menos um de
erro. É o que prova que a validação existe.

## Testes da ponte (Python)

`testes/python/test_ponte.py` cobre:

| Grupo | O que verifica |
|---|---|
| `TestDinheiro` | `formatar_dinheiro`, `converter_dinheiro` e ida-e-volta |
| `TestProtocolo` | `montar_comando`, `interpretar_resposta`, erros e campos reservados |
| `TestIntegracao` | `INFO`, comando desconhecido, comando vazio e acento no texto **executando o MARS de verdade** |

Rodar só eles:

```powershell
python -m unittest discover -s testes\python
```

Os testes de integração se pulam sozinhos quando Java ou `Mars4_5.jar` não estão
disponíveis, então o conjunto nunca falha por falta de ambiente.
