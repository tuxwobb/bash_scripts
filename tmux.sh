#!/bin/bash

set -euo pipefail

ATTACH='false'
USE_DEFAULT_SESSIONS='false'
DEFAULT_SESSIONS=('admin' 'devel' 'task' 'email' 'news')
VERBOSE='false'
SESSIONS=()
LAST_SESSION=''

# usage
usage() {
  echo "Usage: ${0} [-h] [-va] [-d] [-f FILE] [SESSION] [SESSION]..."
  echo "  Script to create and attach tmux sessions."
  echo "    -h       man page"
  echo "    -v       verbose output"
  echo "    -a       attach tmux"
  echo "    -d       create default sessions (${DEFAULT_SESSIONS[*]})"
  echo "    -f FILE  create sessions from file"
  echo
  exit "${1:-1}"
}

# verbose output
log() {
  local MESSAGE="${*}"
  if [[ ${VERBOSE} == 'true' ]]; then
    echo "${MESSAGE}"
  fi
}

# read sessions from file
read_sessions_from_file() {
  log "Reading sessions from file..."
  local FILE="${1}"

  if [[ ! -f "${FILE}" ]]; then
    echo "File '${FILE}' not found." >&2
    exit 1
  fi

  while IFS= read -r SESSION || [[ -n "${SESSION}" ]]; do
    SESSION="${SESSION%$'\r'}"
    [[ -z "${SESSION}" || ${SESSION} == \#* ]] && continue
    SESSIONS+=("${SESSION}")
  done <"${FILE}"
}

# create new session
create_session() {
  if tmux has-session -t "=${1}" 2>/dev/null; then
    echo "Session ${1} already exists" >&2
  else
    tmux new-session -d -s "${1}"
    echo "Session ${1} created"
  fi
}

# attach session
attach_session() {
  if [[ ${ATTACH} == 'true' ]]; then
    log "Attaching to session ${LAST_SESSION}..."
    tmux attach -t "=${LAST_SESSION}"
  fi
}

# print usage in case of no arguments
if [[ ${#} -eq 0 ]]; then
  usage
fi

# parse parameters
while getopts haf:dv OPTION; do
  case ${OPTION} in
  h) # print usage
    usage 0
    ;;
  a) # attach session
    ATTACH='true'
    ;;
  f) # read from file
    read_sessions_from_file "${OPTARG}"
    ;;
  d) # default sessions
    USE_DEFAULT_SESSIONS='true'
    ;;
  v) # verbose output
    VERBOSE='true'
    ;;
  ?) # print usage
    usage
    ;;
  esac
done

shift "$((OPTIND - 1))"

# parse arguments
SESSIONS+=("${@}")

# append default sessions in case of -d
if [[ ${USE_DEFAULT_SESSIONS} == 'true' ]]; then
  log "Appending default sessions..."
  SESSIONS+=("${DEFAULT_SESSIONS[@]}")
fi

if [[ ${#SESSIONS[@]} -eq 0 ]]; then
  echo "No sessions specified." >&2
  usage
fi

# create sessions from array
log "Creating sessions..."
declare -A SEEN=()
for SESSION in "${SESSIONS[@]}"; do
  [[ -n ${SEEN[${SESSION}]:-} ]] && continue
  SEEN[${SESSION}]=1
  create_session "${SESSION}"
  LAST_SESSION="${SESSION}"
done

# attach to last session in case of -a parameter
attach_session
