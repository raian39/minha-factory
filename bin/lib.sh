#!/usr/bin/env bash
# lib.sh — funções comuns dos scripts da fábrica. Use com: source "$(dirname "$0")/lib.sh"
set -euo pipefail

FACTORY_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJETOS_DIR="$FACTORY_DIR/projetos"
EXEC_DIR="$FACTORY_DIR/execucoes"
TEMPLATES_DIR="$FACTORY_DIR/templates"
MAX_RODADAS=3
# Política de merge: riscos que entram sem aprovação humana (gate verde + revisor ok). O resto espera você.
MERGE_AUTOMATICO_RISCOS="low med"

# GitHub CLI recém-instalado pode não estar no PATH da sessão
if ! command -v gh >/dev/null 2>&1 && [ -x "/c/Program Files/GitHub CLI/gh.exe" ]; then
  export PATH="$PATH:/c/Program Files/GitHub CLI"
fi

die()  { echo "ERRO: $*" >&2; exit 1; }
info() { echo "-- $*"; }
agora() { date '+%Y-%m-%d %H:%M:%S'; }

exigir_gh() {
  command -v gh >/dev/null 2>&1 || die "GitHub CLI (gh) não encontrado. Instale e rode 'gh auth login'."
  gh auth status >/dev/null 2>&1 || die "GitHub CLI não autenticado. Rode 'gh auth login'."
}

# ---------- ficha do portfólio ----------
ficha_path() {
  local f="$PROJETOS_DIR/$1.md"
  [ -f "$f" ] || die "projeto '$1' não está no portfólio (falta projetos/$1.md)"
  echo "$f"
}
# A ficha é Markdown para humanos: título "# <nome>" e uma tabela "| Campo | Valor |".
# Os scripts usam a chave (ex.: contrato_ok); a tabela mostra o rótulo (ex.: Contrato OK).
# Se mudar este mapa, mude também o ROTULOS em painel/painel.cs.
ficha_rotulo() {  # <chave> → rótulo exibido na tabela
  case "$1" in
    caminho) echo "Pasta" ;;
    repo) echo "Repositório" ;;
    cliente) echo "Cliente" ;;
    status) echo "Status" ;;
    tipo) echo "Tipo" ;;
    stack) echo "Stack" ;;
    contrato_ok) echo "Contrato OK" ;;
    criado_em) echo "Criado em" ;;
    faturamento_mensal) echo "Faturamento mensal" ;;
    custo_estimado) echo "Custo estimado" ;;
    *) echo "$1" ;;
  esac
}
ficha_get() {  # <projeto> <campo>
  local f; f="$(ficha_path "$1")"
  [ "$2" = "nome" ] && { echo "$1"; return; }
  awk -F'|' -v r="$(ficha_rotulo "$2")" '
    { gsub(/\r/, "") }
    /^\|/ { k = $2; v = $3; gsub(/^[ \t]+|[ \t]+$/, "", k); gsub(/^[ \t]+|[ \t]+$/, "", v)
            if (k == r) { print v; exit } }' "$f"
}
ficha_set() {  # <projeto> <campo> <valor>  — troca a linha da tabela, ou cria logo após a última linha dela
  local f; f="$(ficha_path "$1")"
  [[ "$3" != *"|"* ]] || die "valor não pode ter '|': $3"
  local tmp; tmp="$(mktemp)"
  awk -F'|' -v r="$(ficha_rotulo "$2")" -v v="$3" '
    { gsub(/\r/, ""); l[NR] = $0 }
    /^\|/ { ultima = NR; k = $2; gsub(/^[ \t]+|[ \t]+$/, "", k)
            if (k == r) { l[NR] = "| " r " | " v " |"; feito = 1 } }
    END {
      for (i = 1; i <= NR; i++) {
        print l[i]
        if (i == ultima && !feito) print "| " r " | " v " |"
      }
      if (!ultima) print "| " r " | " v " |"
    }' "$f" > "$tmp"
  cat "$tmp" > "$f"; rm -f "$tmp"
}
projeto_dir() {
  local c; c="$(ficha_get "$1" caminho)"
  [ -n "$c" ] || die "ficha de '$1' sem 'Pasta' na tabela"
  [ -d "$c" ] || die "caminho do projeto '$1' não existe: $c"
  echo "$c"
}
projeto_repo() {
  local r; r="$(ficha_get "$1" repo)"
  if [ -z "$r" ] || [[ "$r" == *"<"* ]]; then
    die "ficha de '$1' sem 'Repositório' (formato usuario/projeto). Crie o repositório no GitHub e preencha projetos/$1.md"
  fi
  echo "$r"
}
# ---------- tipos de projeto e arquivos mínimos do contrato ----------
tipos_projeto() {  # lista os tipos disponíveis: uma pasta por tipo em templates/ com arquitetura.md
  local d
  for d in "$TEMPLATES_DIR"/*/; do
    [ -f "$d/arquitetura.md" ] && basename "$d"
  done
}
exigir_tipo() {  # <tipo>
  local t="$1"
  [ -n "$t" ] && [ -f "$TEMPLATES_DIR/$t/arquitetura.md" ] || \
    die "tipo inválido: '${t}'. Use um destes: $(tipos_projeto | tr '\n' ' ')"
}
# Cria no projeto SÓ o que falta: CLAUDE.md, checks.sh, docs/arquitetura/<tipo>.md e .gitattributes. Nunca sobrescreve.
criar_minimos() {  # <pasta-do-projeto> <nome> <tipo>
  local dir="$1" nome="$2" tipo="$3"
  mkdir -p "$dir/docs/produto/features" "$dir/docs/arquitetura"
  if [ ! -f "$dir/CLAUDE.md" ]; then
    cat > "$dir/CLAUDE.md" <<EOF
# $nome

> Projeto da fábrica (tipo: $tipo). **Leia \`docs/\` antes de tudo.**

## O que é

<uma ou duas frases: o que o produto faz e para quem>

## Como rodar

<comandos para instalar, rodar e testar localmente>

## Onde achar as coisas

- Produto: \`docs/produto/prd.md\` (e \`docs/produto/features/\`)
- Arquitetura: \`docs/arquitetura/\`
- Checks (lint, tipos, testes, build): \`checks.sh\`
EOF
    echo "  + CLAUDE.md"
  fi
  if [ ! -f "$dir/checks.sh" ]; then
    cat > "$dir/checks.sh" <<'EOF'
#!/usr/bin/env bash
# checks.sh — lint, tipos, testes e build do projeto. Sai 0 = passou; qualquer outro código = falhou.
# O gate da fábrica roda este arquivo. Troque o bloco abaixo pelos comandos da stack do projeto
# (quem configura é a issue de fundação, a única que pode alterar este arquivo).
set -euo pipefail

echo "checks.sh ainda não foi configurado para a stack deste projeto." >&2
exit 1
EOF
    chmod +x "$dir/checks.sh" 2>/dev/null || true
    echo "  + checks.sh"
  fi
  if ! ls "$dir"/docs/arquitetura/*.md >/dev/null 2>&1; then
    cp "$TEMPLATES_DIR/$tipo/arquitetura.md" "$dir/docs/arquitetura/$tipo.md"
    echo "  + docs/arquitetura/$tipo.md"
  fi
  if [ ! -f "$dir/.gitattributes" ]; then
    cat > "$dir/.gitattributes" <<'EOF'
# Fim de linha Unix (LF): o checks.sh e os scripts quebram no bash com CRLF ($'\r').
* text=auto eol=lf

# Arquivos do Windows (cmd.exe) com CRLF
*.cmd text eol=crlf
*.bat text eol=crlf
EOF
    echo "  + .gitattributes"
  fi
}

branch_principal() {  # <repo>
  gh repo view "$1" --json defaultBranchRef --jq '.defaultBranchRef.name' 2>/dev/null | tr -d '\r' || echo main
}

# ---------- labels do contrato ----------
garantir_labels() {  # <repo> [slug-do-prd]
  local repo="$1" slug="${2:-}"
  gh label create factory          -R "$repo" --color 5319e7 --description "Pertence à fábrica" --force >/dev/null
  gh label create risco-low        -R "$repo" --color 0e8a16 --description "Risco baixo"  --force >/dev/null
  gh label create risco-med        -R "$repo" --color fbca04 --description "Risco médio"  --force >/dev/null
  gh label create risco-high       -R "$repo" --color d93f0b --description "Risco alto"   --force >/dev/null
  gh label create em-andamento     -R "$repo" --color 1d76db --description "Job da fábrica trabalhando" --force >/dev/null
  gh label create bloqueada-duvida -R "$repo" --color e99695 --description "Esperando resposta humana" --force >/dev/null
  gh label create fundacao         -R "$repo" --color 5d4037 --description "Issue de fundação: pode configurar o checks.sh" --force >/dev/null
  if [ -n "$slug" ]; then
    gh label create "prd:$slug" -R "$repo" --color c5def5 --description "Issues do PRD $slug" --force >/dev/null
  fi
}
