#!/usr/bin/env bash
# instalar.sh — liga a fábrica ao Claude Code deste computador.
# No Windows (PowerShell ou duplo clique), use o instalar.cmd da raiz, que chama este script pelo Git Bash.
#   instalar.sh            instala/atualiza
#   instalar.sh --remover  desfaz (não apaga nada da fábrica)
#
# - skills/*  → ~/.claude/skills/<nome>  por JUNÇÃO (a skill continua morando aqui; melhorias valem na hora)
# - agents/*  → ~/.claude/agents/<nome>  por CÓPIA, com o caminho da fábrica preenchido
#               (mudou algo em agents/? rode este script de novo)
# - grava o caminho da fábrica em ~/.claude/minha-factory.txt (o orquestrador lê dali)
source "$(dirname "$0")/lib.sh"

CL="$HOME/.claude"
MARCA="minha-factory"
if command -v cygpath >/dev/null 2>&1; then FPATH="$(cygpath -m "$FACTORY_DIR")"; else FPATH="$FACTORY_DIR"; fi

eh_nossa_skill() { [ -f "$1/SKILL.md" ] && cmp -s "$1/SKILL.md" "$2/SKILL.md"; }

if [ "${1:-}" = "--remover" ]; then
  for s in "$FACTORY_DIR"/skills/*/; do
    n="$(basename "$s")"; dst="$CL/skills/$n"
    if eh_nossa_skill "$dst" "$s"; then
      if command -v cygpath >/dev/null 2>&1; then MSYS_NO_PATHCONV=1 cmd /c rmdir "$(cygpath -w "$dst")" >/dev/null; else rm "$dst"; fi
      echo "  - skill $n"
    fi
  done
  for a in "$CL"/agents/*.md; do
    [ -f "$a" ] && grep -q "$MARCA" "$a" && rm "$a" && echo "  - agente $(basename "$a")"
  done
  rm -f "$CL/minha-factory.txt"
  echo "Fábrica desligada do Claude Code."
  exit 0
fi

mkdir -p "$CL/skills" "$CL/agents"
echo "$FPATH" > "$CL/minha-factory.txt"

echo "Skills:"
for s in "$FACTORY_DIR"/skills/*/; do
  s="${s%/}"; n="$(basename "$s")"; dst="$CL/skills/$n"
  if [ -e "$dst" ]; then
    if eh_nossa_skill "$dst" "$s"; then echo "  = $n (já ligada)"; else echo "  ! $n: já existe em $dst e não é da fábrica — pulei"; fi
    continue
  fi
  if command -v cygpath >/dev/null 2>&1; then
    MSYS_NO_PATHCONV=1 cmd /c mklink /J "$(cygpath -w "$dst")" "$(cygpath -w "$s")" >/dev/null
  else
    ln -s "$s" "$dst"
  fi
  echo "  + $n"
done

echo "Subagentes:"
for a in "$FACTORY_DIR"/agents/*.md; do
  n="$(basename "$a")"; dst="$CL/agents/$n"
  if [ -f "$dst" ] && ! grep -q "$MARCA" "$dst"; then echo "  ! $n: já existe e não é da fábrica — pulei"; continue; fi
  sed "s|__FACTORY__|$FPATH|g" "$a" > "$dst"
  echo "  + $n"
done

echo
echo "Fábrica instalada a partir de $FPATH"
echo "Abra o Claude Code em qualquer pasta e diga: factory status"
