# Minha Factory — a empresa de software

Esta pasta é a **empresa**. Os projetos são os **produtos**: cada um vive no seu próprio repositório, e a fábrica só guarda ponteiros para eles.

> O fluxo não depende da implementação; a implementação depende do fluxo.

## O que tem aqui

| Pasta/arquivo | Para que serve |
|---|---|
| `fluxo.md` | As 3 fases (Entrada → Ciclo de cada issue → Entrega) e as regras do fluxo |
| `contrato.md` | O que todo projeto precisa ter para entrar na fábrica, e as regras das issues |
| `agents/` | **QUEM**: os 5 subagentes (Revisor de PRD, Decompositor, Planner, Builder, Revisor) |
| `skills/` | **COMO**: a skill do orquestrador (`factory`) e uma skill por subagente |
| `templates/` | Um modelo de `arquitetura.md` por tipo de projeto (`backend/`, `frontend/`, `library/`, `software/`), a ficha e o prompt de ideação |
| `projetos/` | O **portfólio**: uma ficha por projeto (só ponteiros e metadados) |
| `execucoes/` | Histórico de cada job: estado, specs, pareceres, tempo. Criada sozinha no primeiro job; fica fora do git |
| `bin/` | Os scripts determinísticos: fila, gate, contrato, issues, PR, merge, entrega |

## Instalação (uma vez por computador)

Pré-requisitos: **Git for Windows** (traz o Git Bash), **GitHub CLI** (`gh`) e **Claude Code**.

No **PowerShell** (abra um terminal novo depois de instalar o `gh`, para ele entrar no PATH):

```powershell
# 1. autentique o GitHub CLI (abre o navegador)
gh auth login

# 2. instale a fábrica no Claude Code (ou dê duplo clique em instalar.cmd)
.\instalar.cmd
```

Para desfazer: `.\instalar.cmd --remover`. No Git Bash, o equivalente é `bash bin/instalar.sh`.

O instalador liga cada pasta de `skills/` em `~/.claude/skills/` por junção: a skill continua morando aqui, então qualquer melhoria vale na hora em todos os projetos. Os subagentes são **copiados** para `~/.claude/agents/` com o caminho da fábrica preenchido. Se você mudar um arquivo de `agents/`, rode o `instalar.cmd` de novo.

Os outros scripts de `bin/` você não precisa rodar à mão: o Claude Code os executa pelo Git Bash quando você usa os comandos `factory ...`.

## Como usar (dentro do Claude Code, em qualquer pasta)

| Comando | O que faz |
|---|---|
| `factory novo-projeto <nome> <caminho> <tipo> <usuario/repo>` | Cria o projeto (CLAUDE.md, checks.sh, a arquitetura do tipo e um `.gitattributes` com fim de linha LF), faz o commit inicial, envia ao GitHub e registra no portfólio. O repositório é obrigatório |
| `factory registrar <nome> <caminho> [usuario/repo]` | Traz um projeto que já existe para a fábrica e confere o contrato |
| `factory prd <projeto> <arquivo-prd>` | **Fase A**: confere o PRD, decompõe em issues, você aprova, cria as issues |
| `factory run <projeto>` | **Fase B**: executa as issues na ordem; ao acabar, segue para a **Fase C** |
| `factory entrega <projeto> <slug> [arquivo-prd]` | **Fase C**: verifica a entrega e pede o seu aceite |
| `factory status [projeto]` | Mostra o portfólio, ou a fila e os jobs de um projeto |
| `factory regra "<texto>" ["<exemplo ou motivo>"]` | Você discordou do review: a regra nova entra na skill de review |

## Painel (acompanhar a fábrica no navegador)

Dê duplo clique em `painel.cmd`, que abre http://127.0.0.1:5090. Precisa do .NET 10 SDK. Feche a janela para parar o painel.

O painel só lê `projetos/` e `execucoes/`, nunca escreve nada, e se atualiza sozinho a cada 2 s. Ele mostra:
- a fase (A, B ou C);
- o job atual na linha (plan, build, gate, review, aprovação e merge), com o cronômetro da etapa e as rodadas usadas;
- um alerta quando a fábrica está esperando você;
- o quadro das issues (bloqueadas, na fila, em produção, esperando você e concluídas);
- a atividade recente e o tempo de cada issue concluída.

Clique numa issue para ler a spec, o review e os logs do gate. O código fica em `painel/`: o servidor é `painel.cs`, um app de arquivo único do .NET 10, e a página está em `www/`.

**Escritório** (botão 🏢 no painel, ou http://127.0.0.1:5090/escritorio.html): a fábrica vista como um escritório. Cada agente é um funcionário na própria mesa:
- **Produto:** Ana (Revisora de PRD) e Davi (Decompositor).
- **Engenharia:** Paulo (Planner) e Bia (Builder).
- **Qualidade:** G4-T3 (gate) e Rita (Revisora de código).
- **Diretoria:** a sua mesa e o robô M3-RG (merge).

Quem está trabalhando digita, com código na tela e um balão dizendo o que faz. Quem terminou mostra ✓ e quem está livre toma café. A sua mesa toca um sino quando a fábrica espera você.

Para trocar de sala, use as setas, o teclado (← →) ou a planta do prédio. Com "seguir o trabalho" ligado, a câmera vai sozinha para a sala onde algo está acontecendo. Clique num funcionário para ver o que ele produziu. Link direto para uma sala: `escritorio.html#sala=2`.

Para rodar o painel em outra porta, defina a variável de ambiente `PAINEL_PORTA`.

## Começando um produto novo

1. Abra o ChatGPT (ou outro modelo), cole o conteúdo de `templates/prompt-ideacao.md` e converse até o PRD ficar completo.
2. No Claude Code: `factory novo-projeto meu-app E:/projetos/meu-app backend usuario/meu-app`. O tipo é uma pasta de `templates/`: `backend`, `frontend`, `library` ou `software`. O repositório no GitHub é **obrigatório**: se ele já existe, precisa estar vazio; se não existe, peça para a fábrica criar (ela cria privado). O script faz o commit inicial e envia para a `main`.
3. Salve o PRD em `E:/projetos/meu-app/docs/produto/prd.md`.
4. Preencha o `CLAUDE.md` e o `docs/arquitetura/<tipo>.md`. O `checks.sh` de esqueleto falha de propósito: quem configura para a stack é a primeira issue, a de **fundação**, a única que pode alterá-lo.
5. Faça commit e envie (`git add -A && git commit -m "docs: PRD e arquitetura" && git push`). O contrato recusa projeto com mudança não commitada ou não enviada.
6. `factory prd meu-app docs/produto/prd.md` → depois `factory run meu-app`.

Para criar um tipo novo de projeto, crie `templates/<tipo>/arquitetura.md`.

## Crescer com o faturamento

Hoje a fábrica roda **local**, no Claude Code, e termina em **"pronto para deploy"**. O merge já é automático para issues de risco low e med; as de risco high esperam você. Deploy automático e monitoramento ficam para quando a fábrica se provar e o faturamento pagar (Níveis 2 e 3).
