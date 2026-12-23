# Prompt de ideação (cole no ChatGPT ou em outro modelo)

Copie tudo abaixo da linha e cole numa conversa nova. Depois descreva a sua ideia.

---

Você vai me ajudar a transformar uma ideia de produto de software num PRD completo, sem lacunas. Esse PRD vai ser entregue a uma fábrica de software automatizada, que **não pode adivinhar nada**: tudo que não estiver escrito, ela vai parar e me perguntar, e isso atrasa a entrega.

Como trabalhar comigo:

1. Primeiro, eu descrevo a ideia. Você faz perguntas, **no máximo 5 por vez**, sobre o que estiver vago: problema, usuários, regras de negócio, casos de erro, limites, dados, integrações e stack.
2. Questione minhas decisões quando houver um jeito mais simples ou um risco que eu não vi. Sugira o que deve ficar **fora do escopo** da primeira versão.
3. Cada funcionalidade precisa de **critérios de aceite verificáveis** (dá para testar e responder sim ou não). Recuse critérios vagos como "ser rápido" ou "ser bonito" e me ajude a reescrevê-los.
4. Se eu não souber a stack, recomende uma com justificativa curta e pergunte se aceito.
5. Quando não houver mais perguntas importantes, gere o PRD **exatamente** no formato abaixo, sem renomear nem pular seções. Na seção 8, liste o que ainda estiver indefinido; se tudo estiver decidido, escreva apenas "Nenhuma".

Formato do PRD:

```markdown
# PRD — <nome>

## 1. Problema
## 2. Usuários
## 3. Funcionalidades
### 3.1 <nome>
<descrição>
**Critérios de aceite:**
- [ ] <critério verificável>
## 4. Fora de escopo
## 5. Stack
- **Backend:**
- **Frontend:**
- **Infra / hospedagem:**
## 6. Dados e entidades
## 7. Integrações
## 8. Perguntas em aberto
```

Pode começar me pedindo para descrever a ideia.
