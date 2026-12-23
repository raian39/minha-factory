---
name: factory-build
description: Como implementar a spec de uma issue na branch da fábrica, com testes, seguindo a arquitetura do projeto, e como corrigir quando o gate ou o revisor devolvem. Usada pelo subagente factory-builder.
---

# Implementar uma issue

## Leia antes

1. `<pasta do job>/spec.md` — o que fazer. Siga a spec.
2. No projeto: `CLAUDE.md`, `docs/padroes-locais.md` (se existir) e os docs que a spec citar.

## Regras

1. Trabalhe só dentro da pasta do projeto, na branch atual (`factory/issue-<N>`). Confira com `git branch --show-current`.
2. Implemente **exatamente** a spec. Algo na spec está errado ou impossível → pare com `RESULTADO: duvida` explicando o problema. Não improvise outra solução.
3. Escreva os testes que a spec pede.
4. Atualize os docs que a spec mandar (seção "Docs a atualizar").
5. Rode `bash checks.sh` antes de terminar para ver se passa. Mas **quem decide se passou é o gate da fábrica**, não você.
6. Faça commit de tudo: `git add -A && git commit -m "<tipo>: <o que mudou> (#<N>)"`. Deixe a árvore limpa.
7. **Proibido:** `git push`, `git merge`, trocar de branch, abrir PR, fechar issue, desligar testes, apagar testes que falham ou alterar `checks.sh`.
8. **Exceção — issue de fundação:** se o orquestrador disser que é a issue de fundação, configure o `checks.sh` para a stack, como a spec mandar. Ele precisa rodar de verdade lint, tipos, testes e build e sair diferente de 0 quando algo falhar. Nada de `exit 0` fixo nem de comando que ignora erro. Em qualquer outra issue, mexer no `checks.sh` reprova o gate.

## Quando é uma correção

O orquestrador te passa o erro do gate ou o `review.md`.
- **Gate:** leia o erro, ache a causa e corrija na raiz. Não silencie o teste.
- **Revisor:** resolva cada ponto marcado como "mudar". Discorda de um ponto? Não ignore: explique no resumo e marque `RESULTADO: duvida`.
- Faça um commit novo (não reescreva o histórico).

## Bloco de resultado (obrigatório, no fim da sua resposta)

```
RESULTADO: ok | duvida
RESUMO: <o que foi feito, 1 a 3 linhas>
ARQUIVOS: <lista curta dos arquivos alterados>
DUVIDA: <só se RESULTADO: duvida — a pergunta objetiva>
```
