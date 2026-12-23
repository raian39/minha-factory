# Contrato — o que a fábrica exige de cada projeto

A fábrica não conhece a implementação dos projetos. Ela só sabe **onde achar** as coisas, porque todo projeto segue este contrato. Quem confere é `bin/verificar-contrato.sh`.

## Teste para decidir onde algo fica

> "Se eu entregasse este projeto para outra empresa, isso iria junto?"
> **Sim** → fica no projeto. **Não, fica comigo** → fica na fábrica.

## Obrigatório para entrar na fábrica

| Caminho no projeto | O que é |
|---|---|
| `CLAUDE.md` | Porta de entrada: o que é o projeto, como rodar, "leia `docs/` antes de tudo" |
| `checks.sh` | Roda lint, tipos, testes e build. **Sai 0 = passou, qualquer outro código = falhou.** O *como* é do projeto |
| `docs/produto/prd.md` | O PRD principal, no template da fábrica |
| `docs/arquitetura/` | Pelo menos um arquivo `.md`. Projeto novo nasce com `<tipo>.md`, copiado de `templates/<tipo>/arquitetura.md` |
| repositório git | O projeto é um repositório git com remoto `origin` no GitHub (linha **Repositório** na ficha), com a branch principal já enviada (pelo menos o commit inicial) e sem mudanças não commitadas ou não enviadas |

## Cresce com o tempo (recomendado)

| Caminho | O que é |
|---|---|
| `docs/dominio.md` | Regras de negócio e glossário |
| `docs/decisoes/` | Por que escolhemos X em vez de Y (um arquivo por decisão) |
| `docs/padroes-locais.md` | Os padrões de código deste projeto e as exceções às regras de review da fábrica, com o porquê |
| `docs/produto/features/` | PRDs de features novas, depois do lançamento |

## O que NÃO fica no projeto

- Fluxo, skills, subagentes, templates e as suas regras de review → fábrica.
- A ficha do portfólio → `projetos/` na fábrica.
- Estado e histórico dos jobs → `execucoes/` na fábrica.

## Regras das issues

As issues moram nas **GitHub Issues do repositório do produto**. O formato é da fábrica, e `bin/criar-issues.sh` recusa issue fora do formato.

**Corpo obrigatório:**

```markdown
## Descrição
O que fazer e por quê.

## Critérios de aceite
- [ ] critério verificável 1
- [ ] critério verificável 2

## Depende de
#12, #13        ← ou "nenhuma"
```

**Labels:**

| Label | Significado |
|---|---|
| `factory` | A issue pertence à fábrica (só estas entram na fila) |
| `prd:<slug>` | De qual PRD a issue veio (usado na Entrega) |
| `risco-low` / `risco-med` / `risco-high` | Risco avaliado pelo Decompositor |
| `em-andamento` | Um job está trabalhando nela |
| `bloqueada-duvida` | Parada esperando sua resposta |
| `fundacao` | A issue que monta a base do projeto. É a **única** que pode alterar o `checks.sh` (o `gate.sh` reprova qualquer outra que mexa nele). No máximo uma por lote |

**Dependências:** a seção `## Depende de` lista os números das issues. A fila só libera uma issue quando todas as dependências estão fechadas.

**Fechamento:** o PR leva `Closes #N` no corpo; a issue fecha sozinha no merge.

**Branches:** `factory/issue-<N>`.
