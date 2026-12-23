#!/usr/bin/env bash
# fila.sh — decide a PRÓXIMA issue respeitando as dependências (determinístico, sem agente).
#   fila.sh <projeto>            imprime "LIBERADA <n> <título>"            (sai 0)
#                                ou "VAZIA" (nenhuma issue aberta)          (sai 2)
#                                ou "BLOQUEADA" + motivos                   (sai 3)
#   fila.sh <projeto> --listar   mostra todas as issues abertas da fábrica e a situação de cada uma
# Só considera issues com a label 'factory'. Pula 'bloqueada-duvida' e 'em-andamento'.
source "$(dirname "$0")/lib.sh"

projeto="${1:-}"; modo="${2:-}"
[ -n "$projeto" ] || { sed -n '2,8p' "$0"; exit 1; }
exigir_gh
repo="$(projeto_repo "$projeto")"

linhas="$(gh issue list -R "$repo" --label factory --state open --limit 300 --json number,title,labels,body --jq '
  sort_by(.number) | .[] |
  ((.body // "") | [match("(?s)## Depende de\\s*(.*?)(\\n## |\\n---|$)").captures[0].string] | first // "") as $d |
  [ (.number|tostring), .title, ([.labels[].name] | join(",")), ([$d | scan("#([0-9]+)") | .[0]] | join(",")) ] | join("\t")
' | tr -d '\r')"

[ -n "$linhas" ] || { echo "VAZIA"; exit 2; }

declare -A estado_cache=()
fechada() {
  local n="$1"
  if [ -z "${estado_cache[$n]:-}" ]; then
    estado_cache[$n]="$(gh issue view "$n" -R "$repo" --json state --jq .state 2>/dev/null | tr -d '\r' || echo DESCONHECIDA)"
  fi
  [ "${estado_cache[$n]}" = "CLOSED" ]
}

motivos=(); primeira=""
while IFS=$'\t' read -r num titulo labels deps; do
  situacao="liberada"
  if [[ ",$labels," == *",bloqueada-duvida,"* ]]; then situacao="esperando sua resposta (bloqueada-duvida)"
  elif [[ ",$labels," == *",em-andamento,"* ]]; then situacao="em andamento"
  else
    pend=""
    IFS=',' read -ra ds <<< "$deps"
    for d in "${ds[@]}"; do [ -n "$d" ] && ! fechada "$d" && pend="${pend:+$pend, }#$d"; done
    [ -z "$pend" ] || situacao="esperando dependências: $pend"
  fi
  if [ "$modo" = "--listar" ]; then
    printf '#%-5s %-55s %s\n' "$num" "${titulo:0:55}" "$situacao"
  elif [ "$situacao" = "liberada" ] && [ -z "$primeira" ]; then
    primeira="$num"$'\t'"$titulo"
  elif [ "$situacao" != "liberada" ]; then
    motivos+=("#$num ${titulo:0:50} → $situacao")
  fi
done <<< "$linhas"

[ "$modo" = "--listar" ] && exit 0
if [ -n "$primeira" ]; then
  echo "LIBERADA ${primeira%%$'\t'*} ${primeira#*$'\t'}"; exit 0
fi
echo "BLOQUEADA"
for m in "${motivos[@]}"; do echo "  $m"; done
exit 3
