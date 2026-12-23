#!/usr/bin/env bash
# novo-projeto.sh — cria um projeto novo (arquivos mínimos do contrato) e registra no portfólio.
#   novo-projeto.sh <nome> <caminho> <tipo> [usuario/repo] [--criar-repo]
#
#   <nome>        identificador curto, minúsculas e hífens (ex.: app-delivery)
#   <caminho>     pasta do projeto (não pode existir com arquivos)
#   <tipo>        uma pasta de templates/ com arquitetura.md (ex.: backend, frontend, library, software)
#   usuario/repo  repositório no GitHub (opcional agora, obrigatório antes do 'factory prd')
#   --criar-repo  cria o repositório PRIVADO no GitHub com o gh (só use com autorização)
source "$(dirname "$0")/lib.sh"

nome="${1:-}"; caminho="${2:-}"; tipo="${3:-}"; repo="${4:-}"; criar="${5:-}"
[ -n "$nome" ] && [ -n "$caminho" ] && [ -n "$tipo" ] || { sed -n '2,9p' "$0"; exit 1; }
[[ "$nome" =~ ^[a-z0-9][a-z0-9-]*$ ]] || die "nome inválido: use minúsculas, números e hífens"
exigir_tipo "$tipo"
[ ! -f "$PROJETOS_DIR/$nome.md" ] || die "já existe um projeto '$nome' no portfólio"
if [ "$repo" = "--criar-repo" ]; then die "informe o usuario/repo antes de --criar-repo"; fi
if [ -d "$caminho" ] && [ -n "$(ls -A "$caminho" 2>/dev/null)" ]; then
  die "a pasta $caminho já tem arquivos. Para projeto existente use: registrar.sh"
fi

mkdir -p "$caminho"
criar_minimos "$caminho" "$nome" "$tipo"

caminho_abs="$(cd "$caminho" && pwd -W 2>/dev/null || pwd)"
(
  cd "$caminho"
  git init -q -b main
  if [ -n "$repo" ]; then git remote add origin "https://github.com/$repo.git"; fi
)

sed -e "s|<NOME>|$nome|" -e "s|<CAMINHO>|$caminho_abs|" -e "s|<REPO>|$repo|" -e "s|<TIPO>|$tipo|" -e "s|<DATA>|$(date +%Y-%m-%d)|" \
  "$TEMPLATES_DIR/ficha.md" > "$PROJETOS_DIR/$nome.md"

if [ "$criar" = "--criar-repo" ] && [ -n "$repo" ]; then
  exigir_gh
  info "criando repositório privado $repo no GitHub"
  (cd "$caminho" && git add -A && git commit -q -m "Estrutura inicial da fábrica" && \
     gh repo create "$repo" --private --source . --push >/dev/null)
fi

bash "$FACTORY_DIR/bin/ficha.sh" indice >/dev/null
info "projeto '$nome' ($tipo) criado em $caminho_abs e registrado em projetos/$nome.md"
echo
echo "Próximos passos:"
echo "  1. salve o PRD (da ideação) em docs/produto/prd.md"
echo "  2. preencha CLAUDE.md e docs/arquitetura/$tipo.md"
echo "  3. o checks.sh de esqueleto falha de propósito: a issue de fundação configura para a stack"
[ -n "$repo" ] || echo "  4. crie o repositório no GitHub e preencha 'Repositório' em projetos/$nome.md"
echo "  depois: factory prd $nome docs/produto/prd.md"
