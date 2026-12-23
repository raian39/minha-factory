---
name: factory-decompor
description: Como quebrar um PRD aprovado em issues pequenas, ordenadas por dependência, com risco e critérios de aceite, no formato do contrato da fábrica. Usada pelo subagente factory-decompositor.
---

# Decompor um PRD em issues

Você transforma o PRD num plano de trabalho que a fábrica executa **na ordem certa**, uma issue por vez. Um erro aqui se propaga em cadeia: capriche.

## Antes de escrever

Leia, no projeto: `CLAUDE.md`, `docs/arquitetura/`, `docs/dominio.md` e `docs/decisoes/` (se existirem), e o PRD inteiro. Projeto vazio (sem código) → a primeira issue é a **fundação** (estrutura de pastas, configuração, `checks.sh` funcionando com pelo menos um teste). Marque-a com `fundacao: sim` no cabeçalho: é a **única** issue que pode alterar o `checks.sh`, então ela precisa deixá-lo rodando lint, tipos, testes e build da stack. No máximo uma issue de fundação por lote; projeto que já tem código não tem fundação.

## Regras de quebra

1. **Pequena e entregável:** cada issue cabe num PR revisável (alvo: até ~400 linhas alteradas) e deixa o sistema funcionando ao final.
2. **Fatia vertical quando possível:** prefira "cadastrar cliente (API + tela + teste)" a "todas as rotas" depois "todas as telas". Separe backend e frontend só quando a fatia ficar grande demais.
3. **Dependências explícitas e mínimas:** uma issue depende de outra só se **não dá** para fazê-la antes. Nada de corrente artificial: o que é independente fica independente.
4. **Ordem dos arquivos = ordem de execução sugerida.** Uma issue só pode depender de arquivos que vêm **antes** dela.
5. **Critérios de aceite verificáveis**, herdados do PRD. Todo critério do PRD tem que aparecer em pelo menos uma issue.
6. **Risco:**
   - `low` — mudança isolada, fácil de desfazer, sem migração de dados.
   - `med` — muda algo que o usuário vê, endpoint novo, migração só acrescentando.
   - `high` — migração que altera/remove dados, autenticação, pagamento, quebra de contrato de API.
7. **Nada fora do PRD.** Se algo necessário não está no PRD, não invente: termine com `RESULTADO: duvida`.

## Formato — um arquivo por issue em `<pasta do job>/issues/`

Nome: `NN-assunto-curto.md` (ex.: `01-fundacao.md`, `02-cadastro-cliente.md`).

```markdown
titulo: Cadastro de cliente (API + tela)
risco: med
---
## Descrição
O que fazer e por quê, em poucas linhas. Cite a seção do PRD (ex.: PRD 3.2).

## Critérios de aceite
- [ ] critério verificável
- [ ] critério verificável

## Depende de
01
```

Na issue de fundação, acrescente a linha `fundacao: sim` logo depois de `risco:` (antes do `---`).

Em `## Depende de` use: `nenhuma`, números de arquivos deste lote (`01, 03`) ou issues que já existem no GitHub (`#12`).

## Bloco de resultado (obrigatório, no fim da sua resposta)

```
RESULTADO: ok | duvida
RESUMO: <quantas issues, e a ordem em uma linha>
COBERTURA: <confirme que todo critério do PRD está em alguma issue, ou liste o que ficou de fora>
DUVIDA: <só se RESULTADO: duvida — a pergunta objetiva>
```
