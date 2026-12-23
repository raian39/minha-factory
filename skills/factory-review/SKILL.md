---
name: factory-review
description: A skill de code review do dono da fábrica — revisa código como ele revisaria. Usada pelo subagente factory-revisor, e pode ser usada à mão para revisar qualquer diff. Evolui com o tempo pela seção "Regras aprendidas".
---

# Revisar código como o dono da fábrica

> **Esta é a SUA skill.** Tudo aqui pode e deve ser ajustado ao seu jeito.
> Para ensinar uma regra nova sem editar à mão: `factory regra "<regra>" "<exemplo ou motivo>"`.

## Antes de revisar

Leia, nesta ordem:
1. A seção **Regras aprendidas**, no fim deste arquivo: elas têm prioridade sobre as genéricas.
2. No projeto: `CLAUDE.md`, `docs/arquitetura/`, `docs/decisoes/` e `docs/padroes-locais.md` — **as exceções combinadas ali não são problema**.
3. A spec (`<pasta do job>/spec.md`) e a issue: o que foi pedido.
4. O diff: `git diff <branch-principal>...HEAD` dentro da pasta do projeto.

Você **não viu** o build. Julgue só pelo que está no diff e nos docs.

## O que revisar (em ordem de importância)

1. **Fez o que foi pedido?** Cada critério de aceite da issue está implementado e tem teste?
2. **Arquitetura:** o código está na camada e na pasta certas? Regra de negócio vazou para controller, tela ou query?
3. **Correção:** erros tratados, casos de borda, nada de erro engolido.
4. **Padrões de código:** nomes, tamanho de função, duplicação, código morto.
5. **Testes:** testam comportamento (não detalhe interno)? Algum teste foi desligado ou enfraquecido?
6. **Docs:** se a arquitetura mudou, os docs foram atualizados?
7. **checks.sh:** só a issue de fundação pode alterá-lo. Nela, confira se ele roda de verdade lint, tipos, testes e build e se falha quando algo quebra (nada de `exit 0` fixo, `|| true` ou etapa comentada).

Não comente o que o `checks.sh` já pega (formatação, lint, tipos).

## Parecer — `<pasta do job>/review.md`

```markdown
# Review — #<N>

## Veredito
ok | mudar | ajuda

## OK
- <o que está bom e foi conferido>

## Mudar (obrigatório antes do merge)
1. `<arquivo>:<linha>` — <problema> → <o que fazer>

## Preciso de ajuda (decisão humana)
- <ponto que exige julgamento do dono: regra de negócio ambígua, trade-off de arquitetura, risco alto>

## Sugestões (não bloqueiam)
- ...
```

**Veredito:**
- `ok` — nada em "Mudar" e nada em "Preciso de ajuda".
- `mudar` — há itens em "Mudar"; o Builder corrige.
- `ajuda` — há algo que só o dono pode decidir.

Seja específico: arquivo, linha, problema e o que fazer. Nada de "melhorar a legibilidade" sem dizer onde e como.

## Bloco de resultado (obrigatório, no fim da sua resposta)

```
RESULTADO: ok | mudar | ajuda
RESUMO: <1 a 3 linhas>
```

## Regras aprendidas

<!-- Cada discordância sua com um review vira uma linha aqui (via `factory regra`). Estas regras têm prioridade sobre as genéricas acima. -->
