#!/usr/bin/env bash
# politica-merge.sh — decide se o merge da issue é automático ou precisa de você, pelo label de risco.
#   politica-merge.sh <projeto> <issue>
# Imprime "AUTO <risco>" ou "HUMANO <risco>". Sem label de risco → HUMANO (na dúvida, pergunta).
# Os riscos automáticos ficam em MERGE_AUTOMATICO_RISCOS (lib.sh).
source "$(dirname "$0")/lib.sh"

projeto="${1:-}"; issue="${2:-}"
[ -n "$projeto" ] && [ -n "$issue" ] || { sed -n '2,5p' "$0"; exit 1; }
issue="${issue#\#}"
exigir_gh
repo="$(projeto_repo "$projeto")"

risco="$(gh issue view "$issue" -R "$repo" --json labels --jq '[.labels[].name | select(startswith("risco-"))][0] // "" | sub("^risco-"; "")' | tr -d '\r')"
[ -n "$risco" ] || risco="sem-risco"

for r in $MERGE_AUTOMATICO_RISCOS; do
  if [ "$r" = "$risco" ]; then echo "AUTO $risco"; exit 0; fi
done
echo "HUMANO $risco"
