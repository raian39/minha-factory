---
name: factory-checklist-prd
description: Como avaliar a qualidade de um PRD antes de virar issues — critérios testáveis, contradições, lacunas de produto. Usada pelo subagente factory-revisor-prd; pode ser usada à mão para revisar um PRD.
---

# Revisar um PRD

O script `checar-prd.sh` já conferiu o que é mecânico (seções presentes, nenhuma pergunta em aberto, nenhum placeholder). Você avalia o que **exige julgamento**. O objetivo é que nenhuma lacuna de **produto** chegue ao Decompositor.

## O que avaliar

1. **Critérios de aceite testáveis.** Cada critério precisa ser respondível com sim/não ao usar o app. "Ser rápido", "ser intuitivo", "funcionar bem" → lacuna.
2. **Comportamento nos casos de erro.** Para cada funcionalidade com entrada do usuário: o que acontece com dado inválido, vazio, duplicado, sem permissão? Se não está escrito e importa → lacuna.
3. **Contradições.** Uma seção diz uma coisa e outra diz o contrário (ex.: "sem login" em Usuários e "perfil do usuário" em Funcionalidades).
4. **Dados.** Toda funcionalidade que guarda ou mostra algo tem a entidade correspondente em "Dados e entidades"?
5. **Escopo.** Algo em Funcionalidades depende de uma integração que não está em "Integrações"? Algo grande deveria estar em "Fora de escopo"?
6. **Usuários.** Cada funcionalidade diz para qual tipo de usuário é? Há regra de permissão implícita não escrita?

## O que NÃO é lacuna (não reprove por isso)

- Decisões técnicas de **como** implementar (camadas, bibliotecas, nomes de tabelas): isso é trabalho do Planner com os docs de arquitetura.
- Estilo de escrita do PRD.
- Detalhes que têm um padrão óbvio de mercado (ex.: senha com confirmação).

## Parecer

Escreva `parecer-prd.md` na pasta do job:

```markdown
# Parecer do PRD

## Veredito
ok | lacunas

## Lacunas (só se houver)
1. **<seção/funcionalidade>** — <o que falta> — Pergunta para a ideação: "<pergunta objetiva>"

## Observações (não bloqueiam)
- <sugestão>
```

Seja objetivo: no máximo 10 lacunas, as mais importantes primeiro. Cada lacuna vira uma **pergunta pronta** para o usuário levar ao ChatGPT.

## Bloco de resultado (obrigatório, no fim da sua resposta)

```
RESULTADO: ok | lacunas
RESUMO: <1 a 3 linhas>
```
