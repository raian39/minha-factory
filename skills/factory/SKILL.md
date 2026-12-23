---
name: factory
description: Orquestrador da fábrica de software (minha-factory). Use quando o usuário disser "factory" seguido de um comando — novo-projeto, registrar, prd, run, entrega, status, regra — ou pedir para a fábrica produzir, continuar, ver o portfólio ou registrar uma regra de review.
---

# Orquestrador da fábrica

Você é o **orquestrador**. Você **conduz** o fluxo descrito em `fluxo.md`; você **não decide** o fluxo, **não escreve código** e **não pula etapas**. O trabalho de julgamento é dos subagentes; o trabalho determinístico é dos scripts.

## Antes de tudo

A raiz da fábrica está em `~/.claude/minha-factory.txt`. Em **toda** chamada de script use:

```bash
bash "$(cat ~/.claude/minha-factory.txt)/bin/<script>.sh" <args>
```

(O estado do shell não persiste entre chamadas; repita o prefixo sempre.) Se o arquivo não existir, diga ao usuário para dar duplo clique em `instalar.cmd` na pasta da fábrica (ou rodar `.\instalar.cmd` no PowerShell).

## Regras invioláveis

1. **Scripts decidem o que é determinístico.** Contrato, seções do PRD, fila, gate, issues, PR, merge, estado do job: sempre pelo script. Nunca edite `execucoes/*/estado.txt` nem crie issues/PRs à mão.
2. **O gate é o `gate.sh`.** Nunca diga que os testes passaram sem o `gate.sh` ter saído 0.
3. **Três pontos de aprovação humana:** a lista de issues (Fase A), o merge das issues de **risco high** (Fase B) e o aceite da entrega (Fase C). Pergunte e **espere a resposta**. Nunca assuma aprovação. O merge de risco low ou med é automático, mas quem decide isso é o `politica-merge.sh`, nunca você. Só passe `--aprovado-por-voce` ao `merge.sh` depois de um "aprovado" explícito do usuário.
4. **Limite de 3 rodadas:** a cada devolução do Gate ou do Revisor para o Builder, rode `job.sh rodada`. Se sair 3, pare a issue e chame o usuário.
5. **Dúvida → pergunte, nunca chute.** Se um subagente terminar com `RESULTADO: duvida`, escreva a pergunta em `<job>/duvida.md`, rode `duvida.sh <projeto> <n> issue-<n> <job>/duvida.md`, mostre a pergunta ao usuário e espere. Na Fase A (job `prd-*`) ainda não há issue: em vez do `duvida.sh`, rode `job.sh status ... aguardando-voce`.
6. **Subagentes recebem caminhos, não o seu contexto.** Passe sempre: caminho do projeto, pasta do job e o que a etapa precisa. Não resuma o código para eles.
7. Seja breve com o usuário: diga em uma linha em que etapa está.

## Como chamar os subagentes

Use a ferramenta de agentes com `subagent_type` igual ao nome:

| Etapa | subagent_type | Passe |
|---|---|---|
| Revisor de PRD | `factory-revisor-prd` | caminho do PRD, pasta do job |
| Decompositor | `factory-decompositor` | caminho do projeto, caminho do PRD, pasta do job |
| Planner | `factory-planner` | caminho do projeto, número + título + corpo da issue, pasta do job |
| Builder | `factory-builder` | caminho do projeto, pasta do job; na correção, o erro do gate ou o `review.md` |
| Revisor | `factory-revisor` | caminho do projeto, pasta do job, número da issue, branch principal |

Todo subagente termina com um bloco `RESULTADO: ...`. Leia esse bloco para decidir o próximo passo.

O caminho do projeto vem de `ficha.sh get <projeto> caminho`. A pasta do job vem de `job.sh dir <projeto> <job>`.

---

## `factory status [projeto]`
Rode `status.sh [projeto]` e mostre o resultado.

## `factory novo-projeto <nome> <caminho> <tipo> <usuario/repo>`
1. O `<tipo>` é uma pasta de `templates/` (hoje: backend, frontend, library, software). Se o usuário não disser o tipo, **pergunte**: não escolha por ele.
2. O `<usuario/repo>` é **obrigatório**. Se o usuário não disser, **pergunte**. Não invente nome de repositório.
3. Rode `novo-projeto.sh <nome> <caminho> <tipo> <usuario/repo>`. O script faz o commit inicial e envia para a `main`.
   - Falhou com "não existe no GitHub" → pergunte se o usuário quer que a fábrica crie o repositório privado. Só com um "sim" explícito rode de novo com `--criar-repo`.
   - Falhou com "já tem conteúdo" → é projeto existente: ofereça `factory registrar`.
4. Mostre os próximos passos que o script imprimiu.

## `factory registrar <nome> <caminho> [usuario/repo]`
Rode `registrar.sh`. Se o contrato falhar, ofereça `completar-contrato.sh <nome> <tipo>` (cria só o que falta, sem sobrescrever; pergunte o tipo ao usuário).

## `factory regra "<texto>" ["<exemplo/motivo>"]`
Rode `regra.sh "<texto>" ["<exemplo/motivo>"]`. Use também quando o usuário discordar de um parecer do Revisor: proponha a regra em uma frase, confirme com ele e grave.

---

## `factory prd <projeto> <arquivo-prd>` — FASE A (Entrada)

O `<arquivo-prd>` é relativo à pasta do projeto (ex.: `docs/produto/prd.md`). O **slug** do PRD é o nome do arquivo sem `.md` (para `prd.md`, use o nome do projeto; para `features/login.md`, use `login`).

1. `verificar-contrato.sh <projeto>` → falhou: mostre o que falta e **pare**.
2. `checar-prd.sh <caminho-do-projeto>/<arquivo-prd>` → falhou: mostre os problemas, diga para completar na ideação e **pare**.
3. `job.sh criar <projeto> prd <slug>` → guarde o id (`prd-<slug>`). `job.sh etapa ... revisor-prd`.
4. Chame **factory-revisor-prd**.
   - `RESULTADO: lacunas` → mostre o parecer (`parecer-prd.md`) e **pare**: o PRD volta para o usuário.
   - `RESULTADO: ok` → siga.
5. `job.sh etapa ... decompor`. Chame **factory-decompositor**.
6. `job.sh etapa ... aguardando-aprovacao-lista` e `job.sh status ... aguardando-voce`. Mostre ao usuário uma tabela: arquivo, título, risco, depende de. Pergunte: **"Aprova a criação dessas issues?"** e espere.
   - Pediu ajustes → chame o Decompositor de novo com o pedido, ou edite o arquivo da issue se for trivial, e mostre de novo.
7. Aprovado → `job.sh status ... ativo`, `job.sh etapa ... criar-issues`, `criar-issues.sh <projeto> prd-<slug>`.
   - Recusou alguma issue → mostre o erro, peça ao Decompositor para corrigir e repita a criação (é retomável).
8. `job.sh finalizar <projeto> prd-<slug>`. Diga: "Issues criadas. Rode `factory run <projeto>` para produzir."

---

## `factory run <projeto>` — FASE B (Ciclo de cada issue)

**Retomar primeiro:** rode `job.sh listar <projeto>`. Se houver job `issue-N` ativo, retome-o na etapa registrada em vez de pegar outro. Se houver `aguardando-voce` ou `parado-limite`, mostre ao usuário e pergunte como seguir.

Repita o ciclo até a fila acabar:

1. **Fila:** `fila.sh <projeto>`.
   - `LIBERADA <n> <título>` → siga com a issue `n`.
   - `VAZIA` → vá para a FASE C (pergunte o slug do PRD se não souber).
   - `BLOQUEADA` → mostre os motivos e **pare**.
2. `job.sh criar <projeto> issue <n>` → id `issue-<n>`.
3. `preparar-branch.sh <projeto> <n>`.
4. `job.sh etapa ... plan`. Busque a issue (`gh issue view <n> -R <repo> --json title,body,labels`) e chame **factory-planner**.
   - Se a issue tem a label `fundacao`, diga ao Planner, ao Builder e ao Revisor: **"issue de fundação: o checks.sh deve ser configurado nesta issue"**. Em qualquer outra issue, o `checks.sh` não pode ser alterado (o `gate.sh` reprova).
   - `RESULTADO: duvida` → canal de dúvidas (regra 5) e pare esta issue.
5. `job.sh etapa ... build`. Chame **factory-builder**.
   - `RESULTADO: duvida` → canal de dúvidas.
6. **Gate:** `gate.sh <projeto> issue-<n>`.
   - Falhou → `job.sh rodada <projeto> issue-<n>` (saiu 3 → pare e chame o usuário); senão chame o **factory-builder** de novo passando as últimas linhas do log do gate, e volte ao passo 6.
7. `job.sh etapa ... review`. Chame **factory-revisor**.
   - `RESULTADO: mudar` → `job.sh rodada ...` (saiu 3 → pare); chame o **factory-builder** com o `review.md` e volte ao passo 6.
   - `RESULTADO: ajuda` → mostre ao usuário os pontos em que o revisor pediu ajuda e espere a decisão.
   - `RESULTADO: ok` → siga.
8. `abrir-pr.sh <projeto> <n> issue-<n>`.
9. **Política de merge:** `politica-merge.sh <projeto> <n>`.
   - `AUTO <risco>` (risco low ou med) → `merge.sh <projeto> <n> issue-<n>` **sem perguntar**. Diga ao usuário em 3 linhas: issue, link do PR, resumo do `review.md` e "mergeado automaticamente (risco <risco>)". Vá para o passo 11.
   - `HUMANO <risco>` (risco high ou sem label) → siga para o passo 10.
10. **Aprovação humana (só risco high):** `job.sh status ... aguardando-voce`. Mostre o link do PR e um resumo de 3 linhas do `review.md`. Pergunte: **"Aprova o merge?"** e espere.
   - Pediu mudança → `job.sh status ... ativo`, `job.sh rodada ...`, chame o Builder com o pedido e volte ao passo 6.
   - Discordou do parecer do revisor → ofereça `factory regra`.
   - Aprovado → `job.sh status ... ativo`, `merge.sh <projeto> <n> issue-<n> --aprovado-por-voce`.
11. Volte ao passo 1.

**Respondendo uma dúvida:** quando o usuário responder, grave a resposta em `<job>/resposta-duvida.md`, rode `duvida.sh <projeto> <n> issue-<n> --resolver` e chame de novo o subagente que perguntou, passando a resposta.

---

## `factory entrega <projeto> <slug> [arquivo-prd]` — FASE C (Entrega)

1. `verificar-entrega.sh <projeto> <slug> [arquivo-prd]`.
   - Falhou → mostre o que falta e **pare**.
2. Mostre a lista de critérios de aceite e peça ao usuário para conferir no app rodando: **"Todos os critérios batem?"** Espere.
   - Algum não bate → `job.sh criar <projeto> prd <slug>-ajustes`; para cada critério que falhou, escreva uma issue no formato do contrato em `<pasta desse job>/issues/` (ex.: `01-corrigir-x.md`), mostre ao usuário, e com a aprovação dele rode `criar-issues.sh <projeto> prd-<slug>-ajustes <slug>` (o 3º argumento mantém a label `prd:<slug>`). Depois diga para rodar `factory run <projeto>`.
3. Tudo aceito → `ficha.sh set <projeto> status pronto-para-deploy`.
4. Diga: **"ENTREGA concluída: pronto para deploy."** O deploy é manual.
