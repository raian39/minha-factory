#!/usr/bin/env bash
# novo-projeto.sh — cria um projeto novo (arquivos mínimos do contrato), faz o commit inicial,
# envia para o GitHub e registra no portfólio.
#   novo-projeto.sh <nome> <caminho> <tipo> <usuario/repo> [--criar-repo]
#
#   <nome>         identificador curto, minúsculas e hífens (ex.: app-delivery)
#   <caminho>      pasta do projeto (não pode existir com arquivos)
#   <tipo>         uma pasta de templates/ com arquitetura.md (ex.: backend, frontend, library, software)
#   <usuario/repo> repositório no GitHub (OBRIGATÓRIO). Se já existe, precisa estar vazio.
#   --criar-repo   se o repositório não existe, cria PRIVADO no GitHub (só use com autorização)
source "$(dirname "$0")/lib.sh"

nome="${1:-}"; caminho="${2:-}"; tipo="${3:-}"; repo="${4:-}"; criar="${5:-}"
[ -n "$nome" ] && [ -n "$caminho" ] && [ -n "$tipo" ] && [ -n "$repo" ] || { sed -n '2,10p' "$0"; exit 1; }
[[ "$nome" =~ ^[a-z0-9][a-z0-9-]*$ ]] || die "nome inválido: use minúsculas, números e hífens"
[[ "$repo" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] || die "repositório inválido: '$repo'. Use o formato usuario/repo"
[ -z "$criar" ] || [ "$criar" = "--criar-repo" ] || die "argumento desconhecido: $criar"
exigir_tipo "$tipo"
[ ! -f "$PROJETOS_DIR/$nome.md" ] || die "já existe um projeto '$nome' no portfólio"
if [ -d "$caminho" ] && [ -n "$(ls -A "$caminho" 2>/dev/null)" ]; then
  die "a pasta $caminho já tem arquivos. Para projeto existente use: registrar.sh"
fi

# ---------- confere o GitHub ANTES de criar qualquer coisa ----------
exigir_gh
if gh repo view "$repo" >/dev/null 2>&1; then
  repo_existe=1
  [ -z "$(gh api "repos/$repo/branches" --jq '.[].name' 2>/dev/null)" ] || \
    die "o repositório $repo já tem conteúdo. Para projeto existente use: registrar.sh"
else
  repo_existe=0
  [ "$criar" = "--criar-repo" ] || \
    die "o repositório $repo não existe no GitHub. Crie-o vazio no GitHub, ou rode de novo com --criar-repo para a fábrica criar (privado)."
fi

# ---------- cria o projeto e o commit inicial ----------
mkdir -p "$caminho"
criar_minimos "$caminho" "$nome" "$tipo"
caminho_abs="$(cd "$caminho" && pwd -W 2>/dev/null || pwd)"
(
  cd "$caminho"
  git init -q -b main
  git add -A
  git commit -q -m "Estrutura inicial da fábrica"
) || die "não consegui fazer o commit inicial em $caminho_abs (confira git config user.name / user.email)"

sed -e "s|<NOME>|$nome|" -e "s|<CAMINHO>|$caminho_abs|" -e "s|<REPO>|$repo|" -e "s|<TIPO>|$tipo|" -e "s|<DATA>|$(date +%Y-%m-%d)|" \
  "$TEMPLATES_DIR/ficha.md" > "$PROJETOS_DIR/$nome.md"
bash "$FACTORY_DIR/bin/ficha.sh" indice >/dev/null

# ---------- envia para o GitHub ----------
enviado=1
if [ "$repo_existe" -eq 1 ]; then
  (cd "$caminho" && git remote add origin "https://github.com/$repo.git" && git push -q -u origin main) || enviado=0
else
  info "criando repositório privado $repo no GitHub"
  (cd "$caminho" && gh repo create "$repo" --private --source . --remote origin --push >/dev/null) || enviado=0
fi

info "projeto '$nome' ($tipo) criado em $caminho_abs e registrado em projetos/$nome.md"
if [ "$enviado" -eq 1 ]; then
  info "commit inicial enviado para https://github.com/$repo (branch main)"
else
  echo "ATENÇÃO: o envio para o GitHub falhou. Resolva e rode: git -C \"$caminho_abs\" push -u origin main"
  echo "         (sem isso o contrato não passa e a issue de fundação não consegue começar)"
fi
echo
echo "Próximos passos:"
echo "  1. salve o PRD (da ideação) em docs/produto/prd.md"
echo "  2. preencha CLAUDE.md e docs/arquitetura/$tipo.md"
echo "  3. faça commit e envie: git add -A && git commit -m \"docs: PRD e arquitetura\" && git push"
echo "  (o checks.sh de esqueleto falha de propósito: a issue de fundação configura para a stack)"
echo "  depois: factory prd $nome docs/produto/prd.md"
