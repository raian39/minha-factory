#!/usr/bin/env bash
# verificar-contrato.sh — confere se o projeto cumpre o contrato da fábrica (contrato.md).
#   verificar-contrato.sh <projeto>
# Sai 0 se cumpre. Atualiza 'contrato_ok' na ficha.
source "$(dirname "$0")/lib.sh"

projeto="${1:-}"; [ -n "$projeto" ] || { sed -n '2,4p' "$0"; exit 1; }
dir="$(projeto_dir "$projeto")"
falta=()

[ -f "$dir/CLAUDE.md" ]            || falta+=("CLAUDE.md")
[ -f "$dir/checks.sh" ]            || falta+=("checks.sh")
[ -f "$dir/docs/produto/prd.md" ]  || falta+=("docs/produto/prd.md")
if ! ls "$dir"/docs/arquitetura/*.md >/dev/null 2>&1; then falta+=("docs/arquitetura/*.md"); fi
git -C "$dir" rev-parse >/dev/null 2>&1 || falta+=("repositório git (git init)")
r="$(ficha_get "$projeto" repo)"
{ [ -n "$r" ] && [[ "$r" != *"<"* ]]; } || falta+=("'Repositório' na ficha projetos/$projeto.md")

recomendado=()
[ -f "$dir/docs/dominio.md" ]         || recomendado+=("docs/dominio.md")
[ -d "$dir/docs/decisoes" ]           || recomendado+=("docs/decisoes/")
[ -f "$dir/docs/padroes-locais.md" ]  || recomendado+=("docs/padroes-locais.md")

if [ ${#recomendado[@]} -gt 0 ]; then
  echo "Recomendado (não bloqueia): ${recomendado[*]}"
fi

if [ ${#falta[@]} -eq 0 ]; then
  ficha_set "$projeto" contrato_ok sim
  echo "CONTRATO OK: '$projeto' pode entrar na fábrica."
  exit 0
fi

ficha_set "$projeto" contrato_ok nao
echo "CONTRATO INCOMPLETO em '$projeto'. Falta:"
for f in "${falta[@]}"; do echo "  - $f"; done
exit 1
