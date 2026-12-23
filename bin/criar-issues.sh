#!/usr/bin/env bash
# criar-issues.sh — cria no GitHub as issues que o Decompositor escreveu, DEPOIS da sua aprovação.
#   criar-issues.sh <projeto> <job-prd> [slug] (ex.: criar-issues.sh meu-app prd-mvp)
#
# Lê execucoes/<projeto>/<job>/issues/*.md, em ordem. Formato de cada arquivo:
#   titulo: <título>
#   risco: low|med|high
#   fundacao: sim        (opcional; no máximo uma por lote — vira a label 'fundacao')
#   ---
#   ## Descrição
#   ## Critérios de aceite
#   - [ ] ...
#   ## Depende de
#   nenhuma | 01, 02 (outras issues deste lote) | #12 (issue que já existe)
#
# Valida TODAS antes de criar qualquer uma. Retomável: o que já foi criado fica em mapa.txt.
source "$(dirname "$0")/lib.sh"

projeto="${1:-}"; job="${2:-}"
[ -n "$projeto" ] && [ -n "$job" ] || { sed -n '2,16p' "$0"; exit 1; }
jdir="$EXEC_DIR/$projeto/$job"
[ -d "$jdir/issues" ] || die "não há issues em $jdir/issues"
slug="${3:-$(sed -n 's/^ref:[[:space:]]*//p' "$jdir/estado.txt" | tr -d '\r')}"   # 3º arg opcional: slug do PRD
mapa="$jdir/mapa.txt"; touch "$mapa"

campo() { sed -n "1,/^---/s/^$2:[[:space:]]*//p" "$1" | head -n1 | tr -d '\r'; }
local_id() { basename "$1" | grep -oE '^[0-9]+'; }
deps_raw() { awk '/^##[[:space:]]+Depende de/{d=1;next} /^##[[:space:]]/{d=0} d' "$1" | tr -d '\r'; }

mapfile -t arquivos < <(find "$jdir/issues" -maxdepth 1 -name '*.md' | sort)
[ ${#arquivos[@]} -gt 0 ] || die "nenhum arquivo .md em $jdir/issues"

# ---------- validação de tudo ----------
erros=(); vistos=" "; n_fundacao=0
for f in "${arquivos[@]}"; do
  n="$(basename "$f")"; id="$(local_id "$f" || true)"
  fund="$(campo "$f" fundacao)"
  [ -z "$fund" ] || [ "$fund" = "sim" ] || erros+=("$n: 'fundacao:' só aceita 'sim' (ou tire a linha)")
  [ "$fund" = "sim" ] && n_fundacao=$((n_fundacao + 1))
  [ -n "$id" ] || erros+=("$n: o nome do arquivo deve começar com número (ex.: 01-login.md)")
  [ -n "$(campo "$f" titulo)" ] || erros+=("$n: falta 'titulo:'")
  [[ "$(campo "$f" risco)" =~ ^(low|med|high)$ ]] || erros+=("$n: 'risco:' deve ser low, med ou high")
  grep -q '^---' "$f" || erros+=("$n: falta a linha '---' depois do cabeçalho")
  grep -qE '^##[[:space:]]+Descrição' "$f" || erros+=("$n: falta '## Descrição'")
  grep -qE '^##[[:space:]]+Critérios de aceite' "$f" || erros+=("$n: falta '## Critérios de aceite'")
  grep -qE '^[[:space:]]*- \[ \]' "$f" || erros+=("$n: nenhum critério em formato '- [ ]'")
  grep -qE '^##[[:space:]]+Depende de' "$f" || erros+=("$n: falta '## Depende de' (use 'nenhuma')")
  for t in $(deps_raw "$f" | grep -oE '#?[0-9]+' || true); do
    if [[ "$t" != \#* ]] && [[ "$vistos" != *" $((10#$t)) "* ]]; then
      erros+=("$n: depende de '$t', que não vem antes no lote")
    fi
  done
  [ -n "$id" ] && vistos+="$((10#$id)) "
done
[ "$n_fundacao" -le 1 ] || erros+=("há $n_fundacao issues com 'fundacao: sim': só pode haver uma")
if [ ${#erros[@]} -gt 0 ]; then
  echo "ISSUES RECUSADAS (nada foi criado):"; for e in "${erros[@]}"; do echo "  - $e"; done; exit 1
fi

# ---------- criação ----------
exigir_gh
repo="$(projeto_repo "$projeto")"
garantir_labels "$repo" "$slug"
for f in "${arquivos[@]}"; do
  id="$((10#$(local_id "$f")))"
  if grep -q "^$id " "$mapa"; then echo "  = $(basename "$f") já criada: $(grep "^$id " "$mapa" | cut -d' ' -f2)"; continue; fi
  deps=""
  for t in $(deps_raw "$f" | grep -oE '#?[0-9]+' || true); do
    if [[ "$t" == \#* ]]; then real="$t"; else real="$(grep "^$((10#$t)) " "$mapa" | cut -d' ' -f2)"; fi
    deps="${deps:+$deps, }$real"
  done
  corpo="$jdir/.corpo.md"
  awk 'f{print} /^---/{f=1}' "$f" | awk '/^##[[:space:]]+Depende de/{d=1;next} /^##[[:space:]]/{d=0} !d' > "$corpo"
  printf '\n## Depende de\n%s\n\n---\n_Criada pela fábrica a partir do PRD `%s`._\n' "${deps:-nenhuma}" "$slug" >> "$corpo"
  labels=(--label factory --label "prd:$slug" --label "risco-$(campo "$f" risco)")
  [ "$(campo "$f" fundacao)" = "sim" ] && labels+=(--label fundacao)
  url="$(gh issue create -R "$repo" --title "$(campo "$f" titulo)" --body-file "$corpo" "${labels[@]}" | tr -d '\r' | tail -n1)"
  num="#${url##*/}"
  echo "$id $num" >> "$mapa"
  echo "  + $num  $(campo "$f" titulo)  (depende de: ${deps:-nenhuma})"
done
rm -f "$jdir/.corpo.md"
echo "Issues criadas em https://github.com/$repo/issues?q=label%3Aprd%3A$slug"
