#!/usr/bin/env bash
# gate.sh — roda o checks.sh do projeto. É o gate: o agente NUNCA declara que os testes passaram.
#   gate.sh <projeto> <job>
# Sai 0 = passou. Falhou → imprime o final do log (vai de volta para o Builder) e sai 1.
source "$(dirname "$0")/lib.sh"

projeto="${1:-}"; job="${2:-}"
[ -n "$projeto" ] && [ -n "$job" ] || { sed -n '2,4p' "$0"; exit 1; }
dir="$(projeto_dir "$projeto")"
jdir="$EXEC_DIR/$projeto/$job"; mkdir -p "$jdir"
n=$(( $(find "$jdir" -maxdepth 1 -name 'gate-*.log' | wc -l) + 1 ))
log="$jdir/gate-$n.log"

[ -f "$dir/checks.sh" ] || die "o projeto não tem checks.sh (contrato)"
bash "$FACTORY_DIR/bin/job.sh" etapa "$projeto" "$job" "gate (tentativa $n)" >/dev/null

# Só a issue de fundação (label 'fundacao') pode alterar o checks.sh. Nas outras, mexer nele reprova o gate.
if [[ "$job" == issue-* ]]; then
  exigir_gh
  repo="$(projeto_repo "$projeto")"; principal="$(branch_principal "$repo")"
  if [ -n "$(git -C "$dir" diff --name-only "origin/$principal...HEAD" -- checks.sh 2>/dev/null)" ]; then
    labels="$(gh issue view "${job#issue-}" -R "$repo" --json labels --jq '[.labels[].name] | join(",")' | tr -d '\r')"
    if [[ ",$labels," != *",fundacao,"* ]]; then
      echo "checks.sh foi alterado nesta branch. Só a issue de fundação (label 'fundacao') pode alterá-lo: desfaça a mudança no checks.sh." > "$log"
      echo "GATE FALHOU (tentativa $n) — log completo: $log"
      cat "$log"
      exit 1
    fi
  fi
fi

if (cd "$dir" && bash checks.sh) > "$log" 2>&1; then
  echo "GATE OK (tentativa $n) — log: $log"
  exit 0
fi
echo "GATE FALHOU (tentativa $n) — log completo: $log"
echo "----- últimas linhas -----"
tail -n 60 "$log"
exit 1
