#!/usr/bin/env bash
# completar-contrato.sh — cria no projeto SÓ os arquivos mínimos que faltam. Nunca sobrescreve.
#   completar-contrato.sh <projeto> [tipo]
# Cria CLAUDE.md, checks.sh, .gitattributes (LF) e docs/arquitetura/<tipo>.md (se a pasta não tiver nenhum .md).
# O tipo vem do argumento ou da linha 'Tipo' da ficha. O PRD não é criado: ele vem da ideação.
source "$(dirname "$0")/lib.sh"

projeto="${1:-}"; [ -n "$projeto" ] || { sed -n '2,5p' "$0"; exit 1; }
dir="$(projeto_dir "$projeto")"
tipo="${2:-$(ficha_get "$projeto" tipo)}"
exigir_tipo "$tipo"

criar_minimos "$dir" "$projeto" "$tipo"
ficha_set "$projeto" tipo "$tipo"
[ -f "$dir/docs/produto/prd.md" ] || echo "  ! falta docs/produto/prd.md — salve ali o PRD da ideação"
echo "Pronto. Preencha os arquivos novos, faça commit e envie (git add -A && git commit && git push) e rode: bash $FACTORY_DIR/bin/verificar-contrato.sh $projeto"
