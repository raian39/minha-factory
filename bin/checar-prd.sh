#!/usr/bin/env bash
# checar-prd.sh — checagem barata e determinística do PRD (antes de gastar tokens).
#   checar-prd.sh <arquivo-prd>
# Confere: as 8 seções do template, critérios de aceite, placeholders não preenchidos
# e se "Perguntas em aberto" diz "Nenhuma". Sai 0 se está tudo certo.
source "$(dirname "$0")/lib.sh"

prd="${1:-}"; [ -n "$prd" ] || { sed -n '2,5p' "$0"; exit 1; }
[ -f "$prd" ] || die "PRD não encontrado: $prd"
problemas=()

secoes=("Problema" "Usuários" "Funcionalidades" "Fora de escopo" "Stack" "Dados e entidades" "Integrações" "Perguntas em aberto")
for s in "${secoes[@]}"; do
  grep -qiE "^##[[:space:]]+[0-9.]*[[:space:]]*$s" "$prd" || problemas+=("falta a seção '## $s'")
done

grep -qi "Critérios de aceite" "$prd"       || problemas+=("nenhuma funcionalidade tem 'Critérios de aceite'")
grep -qE '^[[:space:]]*- \[[ xX]\]' "$prd"   || problemas+=("nenhum critério de aceite em formato de lista '- [ ]'")

if grep -qE '<(nome|critério|descrição|item|tipo de usuário|o que|linguagem|framework|onde|Entidade|campos|serviço)' "$prd"; then
  problemas+=("ainda há trechos do template não preenchidos (<...>)")
fi

abertas="$(awk '
  BEGIN{IGNORECASE=1}
  /^##[[:space:]]/ { dentro = ($0 ~ /Perguntas em aberto/) ; next }
  dentro && /^[[:space:]]*>/ { next }
  dentro && NF { print }
' "$prd" | tr -d '\r' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')"
if [ -z "$abertas" ]; then
  problemas+=("a seção 'Perguntas em aberto' está vazia: escreva 'Nenhuma' quando tudo estiver decidido")
elif ! echo "$abertas" | grep -qiE '^nenhuma\.?$' || [ "$(echo "$abertas" | wc -l)" -gt 1 ]; then
  problemas+=("ainda há perguntas em aberto no PRD")
fi

n_func="$(grep -cE '^###[[:space:]]' "$prd" || true)"

if [ ${#problemas[@]} -eq 0 ]; then
  echo "PRD OK ($n_func funcionalidades). Pode seguir para o Revisor de PRD."
  exit 0
fi
echo "PRD NÃO PASSOU no checklist:"
for p in "${problemas[@]}"; do echo "  - $p"; done
echo "Volte à ideação (ChatGPT) e complete o PRD."
exit 1
