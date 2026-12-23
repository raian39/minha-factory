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
if ! git -C "$dir" rev-parse >/dev/null 2>&1; then
  falta+=("repositório git (git init)")
elif ! git -C "$dir" remote get-url origin >/dev/null 2>&1; then
  falta+=("remoto 'origin' apontando para o GitHub (git remote add origin https://github.com/<usuario>/<repo>.git)")
elif [ -z "$(git -C "$dir" ls-remote --heads origin 2>/dev/null)" ]; then
  falta+=("commit inicial no GitHub: a branch principal não existe no remoto (git push -u origin main), ou não consegui acessar o GitHub")
else
  [ -z "$(git -C "$dir" status --porcelain)" ] || \
    falta+=("mudanças não commitadas no projeto (git add -A && git commit && git push)")
  if git -C "$dir" rev-parse -q --verify '@{u}' >/dev/null 2>&1; then
    [ "$(git -C "$dir" rev-list --count '@{u}..HEAD')" = "0" ] || \
      falta+=("commits locais não enviados ao GitHub (git push)")
  fi
fi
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
