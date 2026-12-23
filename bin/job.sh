#!/usr/bin/env bash
# job.sh — o ÚNICO escritor do estado dos jobs (execucoes/<projeto>/<job>/estado.txt).
# Agentes nunca editam o estado: o orquestrador chama este script.
#
#   job.sh criar     <projeto> <prd|issue> <ref>   cria (ou retoma) o job e imprime o id
#   job.sh etapa     <projeto> <job> <etapa>       registra a etapa atual
#   job.sh rodada    <projeto> <job>               +1 rodada de correção; sai 3 se passar do limite
#   job.sh status    <projeto> <job> <status>      ativo | aguardando-voce | parado-limite | finalizado
#   job.sh finalizar <projeto> <job>               finaliza e grava a duração
#   job.sh ver       <projeto> <job>               mostra o estado
#   job.sh dir       <projeto> <job>               caminho da pasta do job
#   job.sh listar    <projeto>                     jobs não finalizados
source "$(dirname "$0")/lib.sh"

cmd="${1:-}"; shift || true

job_dir()  { echo "$EXEC_DIR/$1/$2"; }
estado()   { echo "$(job_dir "$1" "$2")/estado.txt"; }
get()      { sed -n "s/^$3:[[:space:]]*//p" "$(estado "$1" "$2")" | head -n1 | tr -d '\r'; }
set_kv()   {
  local f; f="$(estado "$1" "$2")"
  if grep -q "^$3:" "$f"; then sed -i "s|^$3:.*|$3: $4|" "$f"; else echo "$3: $4" >> "$f"; fi
  sed -i "s|^atualizado_em:.*|atualizado_em: $(agora)|" "$f"
}
existe() { [ -f "$(estado "$1" "$2")" ] || die "job '$2' do projeto '$1' não existe"; }
log()    { echo "$(agora)  $3" >> "$(job_dir "$1" "$2")/historico.log"; }

case "$cmd" in
  criar)
    projeto="$1"; tipo="$2"; ref="$3"
    ficha_path "$projeto" >/dev/null
    [[ "$tipo" == "prd" || "$tipo" == "issue" ]] || die "tipo deve ser 'prd' ou 'issue'"
    id="$tipo-$ref"
    d="$(job_dir "$projeto" "$id")"
    if [ -f "$d/estado.txt" ]; then
      if [ "$(get "$projeto" "$id" status)" != "finalizado" ]; then
        echo "$id"; exit 0                       # retoma o job em andamento
      fi
      mv "$d" "$d.$(date +%Y%m%d-%H%M%S)"        # job antigo finalizado vira histórico
    fi
    mkdir -p "$d"
    cat > "$d/estado.txt" <<EOF
projeto: $projeto
tipo: $tipo
ref: $ref
etapa: inicio
rodadas: 0
status: ativo
criado_em: $(agora)
criado_epoch: $(date +%s)
atualizado_em: $(agora)
EOF
    log "$projeto" "$id" "criado"
    echo "$id"
    ;;
  etapa)
    existe "$1" "$2"; set_kv "$1" "$2" etapa "$3"; log "$1" "$2" "etapa: $3"
    ;;
  rodada)
    existe "$1" "$2"
    n=$(( $(get "$1" "$2" rodadas) + 1 ))
    set_kv "$1" "$2" rodadas "$n"; log "$1" "$2" "rodada de correção $n"
    if [ "$n" -ge "$MAX_RODADAS" ]; then
      set_kv "$1" "$2" status parado-limite; log "$1" "$2" "LIMITE de $MAX_RODADAS rodadas atingido"
      echo "LIMITE: $n/$MAX_RODADAS rodadas. Pare e chame o humano."
      exit 3
    fi
    echo "rodada $n/$MAX_RODADAS"
    ;;
  status)
    existe "$1" "$2"
    case "$3" in ativo|aguardando-voce|parado-limite|finalizado) ;; *) die "status inválido: $3";; esac
    set_kv "$1" "$2" status "$3"; log "$1" "$2" "status: $3"
    ;;
  finalizar)
    existe "$1" "$2"
    ini="$(get "$1" "$2" criado_epoch)"; fim="$(date +%s)"; min=$(( (fim - ini) / 60 ))
    set_kv "$1" "$2" status finalizado
    set_kv "$1" "$2" finalizado_em "$(agora)"
    set_kv "$1" "$2" duracao_min "$min"
    log "$1" "$2" "finalizado em ${min} min"
    echo "job $2 finalizado (${min} min, $(get "$1" "$2" rodadas) rodadas de correção)"
    ;;
  ver)
    existe "$1" "$2"; cat "$(estado "$1" "$2")"
    ;;
  dir)
    d="$(job_dir "$1" "$2")"
    if command -v cygpath >/dev/null 2>&1; then cygpath -m "$d"; else echo "$d"; fi
    ;;
  listar)
    projeto="$1"; base="$EXEC_DIR/$projeto"
    [ -d "$base" ] || { echo "(nenhum job)"; exit 0; }
    achou=0
    for e in "$base"/*/estado.txt; do
      [ -f "$e" ] || continue
      st="$(sed -n 's/^status:[[:space:]]*//p' "$e" | tr -d '\r')"
      [ "$st" = "finalizado" ] && continue
      id="$(basename "$(dirname "$e")")"
      et="$(sed -n 's/^etapa:[[:space:]]*//p' "$e" | tr -d '\r')"
      rd="$(sed -n 's/^rodadas:[[:space:]]*//p' "$e" | tr -d '\r')"
      echo "$id  status=$st  etapa=$et  rodadas=$rd"
      achou=1
    done
    [ "$achou" -eq 1 ] || echo "(nenhum job em andamento)"
    ;;
  *)
    sed -n '2,13p' "$0"; exit 1
    ;;
esac
