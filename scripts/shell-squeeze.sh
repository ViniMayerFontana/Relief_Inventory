#!/usr/bin/env bash
# shell-squeeze.sh — interceptação passiva do ai-squeeze para shells de agentes.
#
# Como usar:
#   Interactive shells:   source scripts/shell-squeeze.sh   (via ~/.bashrc ou entrypoint)
#   Agent shells:         export BASH_ENV=/abs/path/to/scripts/shell-squeeze.sh
#     (BASH_ENV precisa ser exportado no AMBIENTE do processo — Dockerfile ENV,
#      compose environment, entrypoint — NÃO no ~/.bashrc: shells não-interativos
#      como `bash -c` nunca leem o .bashrc.)
#
# Comportamento:
#   - Saída em TTY interativo passa intacta (desenvolvedor humano não perde progresso).
#   - Saídas com menos de 20 linhas passam intactas (threshold interno do ai-squeeze).
#   - O exit code do comando real é sempre propagado.
#   - `git diff` NÃO é interceptado de propósito: a compressão genérica trunca o
#     meio da saída, o que pode esconder linhas alteradas numa revisão de código.

# Idempotente: não recarregar se já estiver ativo nesta sessão.
if [ -n "${_SHELL_SQUEEZE_LOADED:-}" ]; then
  return 0 2>/dev/null || exit 0
fi
_SHELL_SQUEEZE_LOADED=1

# Resolve o binário a partir da localização DESTE arquivo (não do cwd — agentes
# podem rodar comandos de qualquer diretório).
_SQUEEZE_BIN="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")/.." && pwd)/node_modules/.bin/squeeze"

__run_squeezed() {
  # Só comprime quando a saída não é um TTY (ex.: agente/pipe). Interativo: direto.
  if [ -x "$_SQUEEZE_BIN" ] && [ ! -t 1 ]; then
    "$_SQUEEZE_BIN" "$* 2>&1"
  else
    "$@"
  fi
}

php() {
  if [ "$1" = "artisan" ] && { [ "$2" = "test" ] || [ "$2" = "migrate" ] || [ "$2" = "db:seed" ]; }; then
    __run_squeezed command php "$@"
  else
    command php "$@"
  fi
}

npx() {
  case "$1" in
    vitest|jest|eslint|tsc|semgrep) __run_squeezed command npx "$@" ;;
    *) command npx "$@" ;;
  esac
}

git() {
  case "$1" in
    # diff fora de propósito: compressão pode esconder linhas do diff (ver cabeçalho).
    log|status) __run_squeezed command git "$@" ;;
    *) command git "$@" ;;
  esac
}
