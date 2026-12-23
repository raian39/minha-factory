#!/usr/bin/env bash
# verificar-entrega.sh — Fase C: confere se o PRD foi entregue e lista os critérios para o seu aceite.
#   verificar-entrega.sh <projeto> <slug-do-prd> [arquivo-prd]
# Confere: nenhuma issue aberta com a label prd:<slug> e checks.sh verde na branch principal.
source "$(dirname "$0")/lib.sh"

projeto="${1:-}"; slug="${2:-}"; prd="${3:-docs/produto/prd.md}"
[ -n "$projeto" ] && [ -n "$slug" ] || { sed -n '2,4p' "$0"; exit 1; }
exigir_gh
dir="$(projeto_dir "$projeto")"; repo="$(projeto_repo "$projeto")"
principal="$(branch_principal "$repo")"
ok=1

abertas="$(gh issue list -R "$repo" --label "prd:$slug" --state open --json number --jq 'length' | tr -d '\r')"
fechadas="$(gh issue list -R "$repo" --label "prd:$slug" --state closed --limit 500 --json number --jq 'length' | tr -d '\r')"
if [ "$abertas" = "0" ]; then echo "[ok] issues do PRD: $fechadas fechadas, nenhuma aberta"
else echo "[x]  ainda há $abertas issue(s) aberta(s) do PRD '$slug'"; ok=0; fi

cd "$dir"
[ -z "$(git status --porcelain)" ] || die "há mudanças não commitadas em $dir"
git checkout -q "$principal" && git pull -q --ff-only origin "$principal"
log="$EXEC_DIR/$projeto/entrega-$slug-checks.log"; mkdir -p "$(dirname "$log")"
if bash checks.sh > "$log" 2>&1; then echo "[ok] checks.sh verde na branch $principal"
else echo "[x]  checks.sh FALHOU na branch $principal (log: $log)"; ok=0; fi

echo
echo "Critérios de aceite para o SEU aceite (confira um a um no app rodando):"
if [ -f "$prd" ]; then grep -E '^[[:space:]]*- \[[ xX]\]' "$prd" | sed 's/^[[:space:]]*/  /'
else echo "  (PRD não encontrado em $prd)"; fi

echo
if [ "$ok" -eq 1 ]; then
  echo "VERIFICAÇÃO AUTOMÁTICA OK. Falta o seu aceite. Se algum critério não bater, vira issue nova."
  exit 0
fi
echo "ENTREGA NÃO ESTÁ PRONTA."
exit 1
