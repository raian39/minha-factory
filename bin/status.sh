#!/usr/bin/env bash
# status.sh — visão da empresa.
#   status.sh              portfólio (todos os projetos)
#   status.sh <projeto>    ficha + jobs em andamento + fila de issues
source "$(dirname "$0")/lib.sh"

projeto="${1:-}"
if [ -z "$projeto" ]; then
  bash "$FACTORY_DIR/bin/ficha.sh" indice
  exit 0
fi

echo "=== Ficha: $projeto ==="
cat "$(ficha_path "$projeto")"
echo
echo "=== Jobs em andamento ==="
bash "$FACTORY_DIR/bin/job.sh" listar "$projeto"
echo
echo "=== Fila de issues ==="
r="$(ficha_get "$projeto" repo)"
if [ -n "$r" ] && [[ "$r" != *"<"* ]] && command -v gh >/dev/null 2>&1; then
  bash "$FACTORY_DIR/bin/fila.sh" "$projeto" --listar || true
else
  echo "(sem repo configurado ou gh indisponível)"
fi
