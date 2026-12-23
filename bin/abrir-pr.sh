#!/usr/bin/env bash
# abrir-pr.sh — envia a branch e abre (ou atualiza) o PR da issue, com 'Closes #N' e o parecer do revisor.
#   abrir-pr.sh <projeto> <issue> <job>
source "$(dirname "$0")/lib.sh"

projeto="${1:-}"; issue="${2:-}"; job="${3:-}"
[ -n "$projeto" ] && [ -n "$issue" ] && [ -n "$job" ] || { sed -n '2,3p' "$0"; exit 1; }
issue="${issue#\#}"
exigir_gh
dir="$(projeto_dir "$projeto")"; repo="$(projeto_repo "$projeto")"
jdir="$EXEC_DIR/$projeto/$job"
branch="factory/issue-$issue"
principal="$(branch_principal "$repo")"
cd "$dir"

[ "$(git rev-parse --abbrev-ref HEAD)" = "$branch" ] || die "o projeto não está na branch $branch"
[ -z "$(git status --porcelain)" ] || die "há mudanças não commitadas: o Builder precisa commitar tudo"
git push -q -u origin "$branch"

titulo="$(gh issue view "$issue" -R "$repo" --json title --jq .title | tr -d '\r')"
corpo="$jdir/pr-body.md"
{
  echo "Closes #$issue"
  echo
  echo "## Spec"
  if [ -f "$jdir/spec.md" ]; then cat "$jdir/spec.md"; else echo "_(sem spec)_"; fi
  echo
  echo "## Parecer do revisor"
  if [ -f "$jdir/review.md" ]; then cat "$jdir/review.md"; else echo "_(sem parecer)_"; fi
  echo
  echo "---"
  echo "_PR aberto pela fábrica. Gate: verde. Merge pela política de risco: low/med automático, high com aprovação humana._"
} > "$corpo"

existente="$(gh pr list -R "$repo" --head "$branch" --state open --json number --jq '.[0].number // empty' | tr -d '\r')"
if [ -n "$existente" ]; then
  gh pr edit "$existente" -R "$repo" --body-file "$corpo" >/dev/null
  echo "PR #$existente atualizado: https://github.com/$repo/pull/$existente"
else
  url="$(gh pr create -R "$repo" --head "$branch" --base "$principal" --title "$titulo (#$issue)" --body-file "$corpo" | tr -d '\r' | tail -n1)"
  echo "PR aberto: $url"
fi
bash "$FACTORY_DIR/bin/job.sh" etapa "$projeto" "$job" "PR aberto" >/dev/null
