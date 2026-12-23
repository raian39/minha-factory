#!/usr/bin/env bash
# duvida.sh — canal de dúvidas: trava a issue e registra a pergunta (o agente pergunta, nunca chuta).
#   duvida.sh <projeto> <issue> <job> <arquivo-com-a-pergunta>   trava e pergunta
#   duvida.sh <projeto> <issue> <job> --resolver                 destrava (depois da sua resposta)
source "$(dirname "$0")/lib.sh"

projeto="${1:-}"; issue="${2:-}"; job="${3:-}"; arg="${4:-}"
[ -n "$projeto" ] && [ -n "$issue" ] && [ -n "$job" ] && [ -n "$arg" ] || { sed -n '2,4p' "$0"; exit 1; }
issue="${issue#\#}"
exigir_gh
repo="$(projeto_repo "$projeto")"

if [ "$arg" = "--resolver" ]; then
  gh issue edit "$issue" -R "$repo" --remove-label bloqueada-duvida >/dev/null
  bash "$FACTORY_DIR/bin/job.sh" status "$projeto" "$job" ativo
  echo "Issue #$issue destravada. O job continua."
  exit 0
fi

[ -f "$arg" ] || die "arquivo da pergunta não encontrado: $arg"
corpo="$(mktemp)"
{ echo "### ❓ Dúvida da fábrica"; echo; cat "$arg"; echo; echo "_Responda aqui ou na sessão do Claude Code. A issue fica parada até a resposta._"; } > "$corpo"
gh issue comment "$issue" -R "$repo" --body-file "$corpo" >/dev/null
gh issue edit "$issue" -R "$repo" --add-label bloqueada-duvida >/dev/null
rm -f "$corpo"
bash "$FACTORY_DIR/bin/job.sh" status "$projeto" "$job" aguardando-voce
echo "Issue #$issue travada com a dúvida registrada: https://github.com/$repo/issues/$issue"
