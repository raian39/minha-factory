# Fluxo da fábrica

**Início:** um PRD aprovado (projeto novo ou feature nova).
**Fim:** a Entrega — o produto ou a feature **pronto para deploy**.

A ideação acontece **fora** da fábrica (ChatGPT ou outro modelo, usando `templates/prompt-ideacao.md`). A fábrica recebe o PRD já com as lacunas de produto resolvidas.

## Quem faz o quê

| Quem | Papel |
|---|---|
| **Você** | Ideação, aprovar a lista de issues, aprovar o merge das issues de risco high, responder dúvidas, aceitar a entrega |
| **Orquestrador** | Sua sessão do Claude Code com a skill `factory`. Conduz as fases, chama subagentes e scripts. **Não decide o fluxo**: segue este arquivo |
| **Subagentes** | Fazem o trabalho de julgamento, cada um com uma skill e só as ferramentas do seu papel |
| **Scripts** (`bin/`) | Tudo que é determinístico: contrato, seções do PRD, fila, gate, issues, PR, merge, estado do job, entrega |

## Fase A — Entrada

1. **Contrato** — `bin/verificar-contrato.sh <projeto>`. Falhou → pare e mostre o que falta.
2. **Seções do PRD** — `bin/checar-prd.sh <arquivo>`. Falhou → o PRD volta para você.
3. **Revisor de PRD** (subagente) — avalia o que o script não consegue: critérios testáveis, contradições, lacunas. Lacunas → o PRD volta para você.
4. **Decompositor** (subagente) — escreve as issues em arquivos, com dependências. **Ainda não cria nada no GitHub.**
5. **Você aprova a lista** — o orquestrador mostra títulos, dependências e riscos. Você aprova, pede ajustes ou corta.
6. **Criar issues** — `bin/criar-issues.sh` cria cada issue no repositório do produto (valida o formato).

## Fase B — Ciclo de cada issue (repete até acabar)

1. **Fila** — `bin/fila.sh <projeto>` devolve a próxima issue liberada (dependências fechadas, sem dúvida pendente).
2. **Branch** — `bin/preparar-branch.sh <projeto> <issue>`.
3. **Planner** (subagente) — lê `CLAUDE.md` e `docs/` do projeto e escreve a spec da issue.
4. **Builder** (subagente) — implementa a spec na branch, atualiza os docs se a arquitetura mudou, faz commit.
5. **Gate** — `bin/gate.sh <projeto> <job>` roda o `checks.sh` do projeto. Falhou → volta para o Builder com o erro. O `checks.sh` só pode ser alterado na issue de **fundação** (label `fundacao`): se outra issue mexer nele, o gate reprova.
6. **Revisor** (subagente, contexto limpo) — revisa o diff com a **sua** skill. "mudar" → volta para o Builder.
7. **Abrir PR** — `bin/abrir-pr.sh` (corpo com `Closes #N` e o parecer do revisor).
8. **Política de merge** — `bin/politica-merge.sh` lê o label de risco da issue. **low/med → merge automático**: gate verde e revisor ok bastam. **high (ou sem label) → você aprova o merge.** Os riscos automáticos ficam em `MERGE_AUTOMATICO_RISCOS`, no `bin/lib.sh`.
9. **Merge** — `bin/merge.sh` faz o merge, a issue fecha, o job é finalizado. O script se recusa a mergear uma issue high sem `--aprovado-por-voce`.

## Fase C — Entrega

1. **Verificar** — `bin/verificar-entrega.sh <projeto> <slug> [arquivo-prd]`: nenhuma issue aberta do PRD, `checks.sh` verde na branch principal.
2. **Seu aceite** — o orquestrador lista os critérios de aceite do PRD e você confere um a um. Algo não bateu → vira issue nova e volta para a Fase B.
3. **Ficha** — `bin/ficha.sh set <projeto> status pronto-para-deploy`.
4. **ENTREGA** — pronto para deploy. O deploy é manual por enquanto.

## Regras que valem em todas as fases

- **Limite de 3 rodadas** por issue (Gate ou Revisor devolvendo para o Builder). Na 3ª falha, o job para e chama você. Quem conta é o script `bin/job.sh`, não o agente.
- **Canal de dúvidas**: qualquer subagente com dúvida **para e pergunta, nunca chuta**. O orquestrador roda `bin/duvida.sh <projeto> <issue> <job> <arquivo>` (label `bloqueada-duvida` + comentário na issue). Na Fase A ainda não há issue: a dúvida só é mostrada a você e o job fica `aguardando-voce`. Você responde na issue ou na conversa; o orquestrador roda `bin/duvida.sh <projeto> <issue> <job> --resolver` e o job continua.
- **O agente nunca declara "os testes passaram"**: quem diz é o `gate.sh`.
- **O estado do job só é escrito por `bin/job.sh`.** Se a sessão cair, `factory run` retoma de onde parou.
- **Discordou do review?** `factory regra "<texto>"` — a regra entra na skill de review e vale para todos os projetos.
