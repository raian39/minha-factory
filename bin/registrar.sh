#!/usr/bin/env bash
# registrar.sh — traz um projeto que JÁ EXISTE para o portfólio e confere o contrato.
#   registrar.sh <nome> <caminho> [usuario/repo]
# Se o repo não for informado, tenta descobrir pelo 'origin' do git.
source "$(dirname "$0")/lib.sh"

nome="${1:-}"; caminho="${2:-}"; repo="${3:-}"
[ -n "$nome" ] && [ -n "$caminho" ] || { sed -n '2,4p' "$0"; exit 1; }
[[ "$nome" =~ ^[a-z0-9][a-z0-9-]*$ ]] || die "nome inválido: use minúsculas, números e hífens"
[ -d "$caminho" ] || die "pasta não existe: $caminho"
[ ! -f "$PROJETOS_DIR/$nome.md" ] || die "já existe um projeto '$nome' no portfólio"

if [ -z "$repo" ] && git -C "$caminho" rev-parse >/dev/null 2>&1; then
  url="$(git -C "$caminho" remote get-url origin 2>/dev/null || true)"
  repo="$(echo "$url" | sed -E 's#^(https://github.com/|git@github.com:)##; s#\.git$##')"
  [[ "$repo" == */* ]] || repo=""
fi

caminho_abs="$(cd "$caminho" && pwd -W 2>/dev/null || pwd)"
sed -e "s|<NOME>|$nome|" -e "s|<CAMINHO>|$caminho_abs|" -e "s|<REPO>|$repo|" -e "s|<TIPO>||" -e "s|<DATA>|$(date +%Y-%m-%d)|" \
  "$TEMPLATES_DIR/ficha.md" > "$PROJETOS_DIR/$nome.md"
ficha_set "$nome" status em-desenvolvimento

info "projeto '$nome' registrado (repo: ${repo:-não encontrado})"
bash "$FACTORY_DIR/bin/verificar-contrato.sh" "$nome" || {
  echo
  echo "Para criar só o que falta (sem sobrescrever nada), escolha o tipo ($(tipos_projeto | tr "\n" " " | sed "s/ $//")):"
  echo "  bash $FACTORY_DIR/bin/completar-contrato.sh $nome <tipo>"
}
