# Publicação das branches (Opção A)

Fluxo escolhido pelo grupo: **uma branch por tarefa → publicar cada uma → abrir
um Pull Request para a `main`**.

Este documento é o passo a passo. Nada aqui é feito automaticamente: a
publicação só acontece quando alguém roda `git push`.

## Situação atual

```
* chore/estrutura-pastas   [origin/chore/estrutura-pastas]
  main                    [origin/main]
```

A branch de estrutura foi publicada e o Pull Request está aberto para a `main`.
A `main` local continua idêntica à do GitHub.

## Antes de publicar

1. Rode os testes:

   ```powershell
   .\scripts\testar.ps1
   ```

2. Confira o que vai subir:

   ```powershell
   git log --oneline main..HEAD
   git diff --stat main..HEAD
   ```

3. Confira que não há lixo (`dados/`, `__pycache__`, build):

   ```powershell
   git status --short
   ```

## Publicar uma branch

```powershell
git switch chore/estrutura-pastas
git push -u origin chore/estrutura-pastas
```

O `-u` liga a branch local à remota. Depois disso, `git push` sozinho já basta.

No GitHub Desktop o botão equivalente é **Publish branch**.

## Abrir o Pull Request

1. No GitHub, abra o repositório → aba **Pull requests** → **New pull request**
2. **base:** `main` — **compare:** `chore/estrutura-pastas`
3. O modelo de `.github/pull_request_template.md` é preenchido automaticamente
4. Preencha o checklist e peça revisão de outro integrante

## Regra importante: branches empilhadas

Se uma branch foi criada **em cima** de outra ainda não mesclada, o PR dela
**não** pode ter `main` como base. Exemplo:

```
main
 └── chore/estrutura-pastas
      └── feat/despacho-comandos
```

Aqui:

| Branch | Base do PR | Por quê |
|---|---|---|
| `chore/estrutura-pastas` | `main` | é a primeira da pilha |
| `feat/despacho-comandos` | `chore/estrutura-pastas` | depende dos commits dela |

Se colocar `main` como base da segunda, o PR mostra também os commits da
primeira. Escolher a base certa mantém a revisão pequena.

Depois que o PR da base for mesclado, o GitHub troca a base do PR seguinte para
`main` sozinho.

## Ordem de publicação

Publique **de baixo para cima** na pilha:

```powershell
git push -u origin chore/estrutura-pastas
# abrir e mesclar o PR dela

git push -u origin feat/proxima-tarefa
# abrir o PR com base na branch anterior
```

## Depois do merge

```powershell
git switch main
git pull
git branch -d chore/estrutura-pastas
```

## Verificar o que está publicado

```powershell
git branch -vv     # branch sem [origin/...] = ainda local
git branch -r      # branches que existem no GitHub
```

## Se precisar desfazer

Local (a branch nunca foi publicada):

```powershell
git switch main
git branch -D chore/estrutura-pastas
```

Remoto (a branch já foi publicada):

```powershell
git push origin --delete chore/estrutura-pastas
```

## Ajustes no GitHub (feitos uma vez, pela interface)

Depois do primeiro push, o dono do repositório pode:

- marcar a `main` como **protected** (exigir PR e revisão para mesclar)
- habilitar **Require pull request reviews before merging**

Isso é configuração do GitHub, não do Git local — só pode ser feito no site.
