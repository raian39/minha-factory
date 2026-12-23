#!/usr/bin/env bash
# preparar-branch.sh — deixa o projeto na branch factory/issue-<N>, atualizada a partir da principal.
#   preparar-branch.sh <projeto> <issue>
# Marca a issue com 'em-andamento'. Se a branch já existe (job retomado), só faz checkout.
source "$(dirname "$0")/lib.sh"

projeto="${1:-}"; issue="${2:-}"
[ -n "$projeto" ] && [ -n "$issue" ] || { sed -n '2,4p' "$0"; exit 1; }
issue="${issue#\#}"
exigir_gh
dir="$(projeto_dir "$projeto")"; repo="$(projeto_repo "$projeto")"
principal="$(branch_principal "$repo")"
branch="factory/issue-$issue"
cd "$dir"

if [ -n "$(git status --porcelain)" ]; then
  atual="$(git rev-parse --abbrev-ref HEAD)"
  [ "$atual" = "$branch" ] || die "há mudanças não commitadas em $dir (branch $atual). Resolva antes."
fi

git fetch -q origin || die "não consegui falar com o remoto 'origin'"
if git rev-parse --verify -q "$branch" >/dev/null; then
  git checkout -q "$branch"
  info "retomando a branch existente $branch"
else
  git checkout -q "$principal" && git pull -q --ff-only origin "$principal"
  git checkout -q -b "$branch"
  info "branch $branch criada a partir de $principal"
fi
gh issue edit "$issue" -R "$repo" --add-label em-andamento >/dev/null
echo "$branch"
