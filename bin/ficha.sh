#!/usr/bin/env bash
# ficha.sh — lê e altera as fichas do portfólio, e regenera o índice.
#   ficha.sh get <projeto> <campo>
#   ficha.sh set <projeto> <campo> <valor>
#   ficha.sh ver <projeto>
#   ficha.sh indice                     regenera projetos/_indice.md
source "$(dirname "$0")/lib.sh"

gerar_indice() {
  local out="$PROJETOS_DIR/_indice.md"
  {
    echo "# Portfólio da fábrica"
    echo
    echo "> Gerado por \`bin/ficha.sh indice\` em $(agora). Não edite à mão: edite as fichas."
    echo
    echo "| Projeto | Status | Stack | Cliente | Contrato | Repo |"
    echo "|---|---|---|---|---|---|"
    local f n
    for f in "$PROJETOS_DIR"/*.md; do
      [ -f "$f" ] || continue
      n="$(basename "$f" .md)"; [ "$n" = "_indice" ] && continue
      echo "| $n | $(ficha_get "$n" status) | $(ficha_get "$n" stack) | $(ficha_get "$n" cliente) | $(ficha_get "$n" contrato_ok) | $(ficha_get "$n" repo) |"
    done
  } > "$out"
  cat "$out"
}

case "${1:-}" in
  get)    ficha_get "$2" "$3" ;;
  set)    ficha_set "$2" "$3" "$4"; gerar_indice >/dev/null; echo "$2.$3 = $4" ;;
  ver)    cat "$(ficha_path "$2")" ;;
  indice) gerar_indice ;;
  *)      sed -n '2,6p' "$0"; exit 1 ;;
esac
