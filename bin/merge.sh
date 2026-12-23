#!/usr/bin/env bash
# merge.sh — faz o merge do PR da issue (automático para risco low/med; high só com sua aprovação), fecha a issue e finaliza o job.
#   merge.sh <projeto> <issue> <job> [--aprovado-por-voce]
# Sem --aprovado-por-voce, só faz o merge se politica-merge.sh disser AUTO (risco low/med).
source "$(dirname "$0")/lib.sh"

projeto="${1:-}"; issue="${2:-}"; job="${3:-}"; aprovacao="${4:-}"
[ -n "$projeto" ] && [ -n "$issue" ] && [ -n "$job" ] || { sed -n '2,4p' "$0"; exit 1; }
issue="${issue#\#}"
exigir_gh
dir="$(projeto_dir "$projeto")"; repo="$(projeto_repo "$projeto")"
branch="factory/issue-$issue"
principal="$(branch_principal "$repo")"

if [ "$aprovacao" != "--aprovado-por-voce" ]; then
  politica="$(bash "$FACTORY_DIR/bin/politica-merge.sh" "$projeto" "$issue")"
  [[ "$politica" == AUTO* ]] || die "merge da #$issue precisa da sua aprovação ($politica). Rode de novo com --aprovado-por-voce depois do ok."
  bash "$FACTORY_DIR/bin/job.sh" etapa "$projeto" "$job" "merge automatico (risco ${politica#AUTO })" >/dev/null
else
  bash "$FACTORY_DIR/bin/job.sh" etapa "$projeto" "$job" "merge (aprovado por você)" >/dev/null
fi

pr="$(gh pr list -R "$repo" --head "$branch" --state open --json number --jq '.[0].number // empty' | tr -d '\r')"
[ -n "$pr" ] || die "não há PR aberto para $branch"

gh pr merge "$pr" -R "$repo" --squash --delete-branch >/dev/null
info "PR #$pr mergeado (squash)"

if [ "$(gh issue view "$issue" -R "$repo" --json state --jq .state | tr -d '\r')" != "CLOSED" ]; then
  gh issue close "$issue" -R "$repo" --comment "Fechada pela fábrica após o merge do PR #$pr." >/dev/null
fi
gh issue edit "$issue" -R "$repo" --remove-label em-andamento >/dev/null 2>&1 || true

cd "$dir"
git checkout -q "$principal" && git pull -q --ff-only origin "$principal"
git branch -D "$branch" >/dev/null 2>&1 || true

bash "$FACTORY_DIR/bin/job.sh" finalizar "$projeto" "$job"
