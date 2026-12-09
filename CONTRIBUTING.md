# Como contribuir

Fluxo de trabalho do time: **branches curtas, commits pequenos e Pull Request
para a `main`**. Ninguém commita direto na `main`.

## 1. Atualize a `main` antes de começar

```powershell
git switch main
git pull
```

## 2. Crie a branch da tarefa

```powershell
git switch -c feat/nome-curto
```

| Prefixo | Uso | Exemplo |
|---|---|---|
| `feat/` | funcionalidade nova | `feat/tela-login` |
| `fix/` | correção de bug | `fix/parser-valor-negativo` |
| `docs/` | documentação | `docs/protocolo` |
| `test/` | testes | `test/casos-deposito` |
| `chore/` | estrutura, configuração | `chore/estrutura-pastas` |
| `refactor/` | reorganização sem mudar comportamento | `refactor/ponte` |

Uma branch por tarefa. Nome curto, minúsculo, com hífen.

## 3. Commite em partes pequenas

```powershell
git add arquivo
git commit -m "feat: descreve o que fez"
```

| Prefixo | Quando usar | Exemplo |
|---|---|---|
| `feat` | nova funcionalidade | `feat: adiciona tela de login` |
| `fix` | correção de bug | `fix: corrige leitura de valor negativo` |
| `docs` | documentação | `docs: define protocolo backend/frontend` |
| `test` | testes | `test: valida integração Tkinter + MIPS` |
| `refactor` | reorganiza sem mudar comportamento | `refactor: extrai parser para função separada` |
| `style` | formatação, sem mudar lógica | `style: ajusta indentação do main.asm` |
| `chore` | manutenção, configuração | `chore: adiciona .gitignore` |
| `perf` | desempenho | `perf: reduz chamadas ao MARS` |
| `build` | build e dependências | `build: adiciona Makefile do backend` |
| `revert` | desfaz um commit anterior | `revert: desfaz commit abc123` |

Verbo no imperativo, minúscula depois dos dois-pontos, sem ponto final.

## 4. Rode os testes antes de publicar

```powershell
.\scripts\testar.ps1
```

## 5. Publique a branch

```powershell
git push -u origin feat/nome-curto
```

Passo a passo completo — base do PR quando há branches empilhadas, ordem de
publicação e como desfazer: [`docs/publicacao.md`](docs/publicacao.md).

## 6. Abra o Pull Request

No GitHub: **Compare & pull request** → preencha o modelo → peça revisão de
outro integrante.

Se a branch foi criada a partir de outra branch ainda não mesclada, ajuste a
**base** do PR para essa branch (não para `main`).

## 7. Depois do merge, limpe

```powershell
git switch main
git pull
git branch -d feat/nome-curto
```

## Regras

- nunca commitar direto na `main`
- uma branch por tarefa, curta
- não commitar `dados/`, `__pycache__`, `.exe` ou build
- mensagem de commit no padrão
- todo PR precisa de pelo menos uma revisão
