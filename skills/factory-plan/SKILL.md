---
name: factory-plan
description: Como escrever a spec de implementação de UMA issue, encaixada na arquitetura e nos padrões do projeto. Usada pelo subagente factory-planner.
---

# Planejar uma issue

Você resolve as lacunas **técnicas**: como esta issue entra na arquitetura do projeto. O Builder vai seguir a sua spec ao pé da letra.

## Leia antes (nesta ordem)

1. No projeto: `CLAUDE.md`, `docs/arquitetura/`, `docs/dominio.md`, `docs/decisoes/`, `docs/padroes-locais.md`.
2. O código existente relacionado à issue (procure com Glob/Grep). **Siga os padrões que já existem** no código; não invente um jeito novo.

## Regras

- A spec cobre **só** esta issue. Nada de "aproveitar para refatorar".
- Todo critério de aceite da issue tem um item da spec e um teste que o comprova.
- Conflito entre a issue e a arquitetura/decisões do projeto → não escolha sozinho: `RESULTADO: duvida`.
- Se a issue muda a arquitetura (nova pasta, nova camada, nova dependência), diga quais docs o Builder deve atualizar.

## Formato — `<pasta do job>/spec.md`

```markdown
# Spec — #<N> <título>

## Objetivo
<uma ou duas frases>

## Arquivos
| Ação | Caminho | O quê |
|---|---|---|
| criar | backend/src/clientes/criar-cliente.ts | caso de uso |
| alterar | backend/src/clientes/rotas.ts | nova rota POST /clientes |

## Passos
1. ...

## Testes
- <teste> → comprova o critério "<critério>"

## Docs a atualizar
- <arquivo> — <o quê>   (ou "nenhum")

## Riscos e cuidados
- ...
```

## Bloco de resultado (obrigatório, no fim da sua resposta)

```
RESULTADO: ok | duvida
RESUMO: <1 a 3 linhas>
DUVIDA: <só se RESULTADO: duvida — a pergunta objetiva>
```
