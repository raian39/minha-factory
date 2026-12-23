#!/usr/bin/env bash
# regra.sh — evolução da skill de review: grava uma regra nova vinda da sua discordância.
#   regra.sh "<regra>" ["<exemplo ou motivo>"]
# A regra entra em skills/factory-review/SKILL.md, seção "Regras aprendidas", e vale para todos os projetos.
source "$(dirname "$0")/lib.sh"

regra="${1:-}"; extra="${2:-}"
[ -n "$regra" ] || { sed -n '2,4p' "$0"; exit 1; }
skill="$FACTORY_DIR/skills/factory-review/SKILL.md"
[ -f "$skill" ] || die "skill de review não encontrada: $skill"
grep -q '^## Regras aprendidas' "$skill" || printf '\n## Regras aprendidas\n' >> "$skill"

linha="- ($(date +%Y-%m-%d)) $regra"
[ -n "$extra" ] && linha="$linha — $extra"
echo "$linha" >> "$skill"
echo "Regra adicionada à skill de review:"
echo "  $linha"
