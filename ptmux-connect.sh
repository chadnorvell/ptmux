#!/usr/bin/env bash
#
# Attach to a persistent tmux session through a throwaway grouped session,
# locally or over SSH. Disconnecting (prefix-d or closing the terminal) tears
# down only your grouped session - whatever runs inside the persistent session
# keeps running. The persistent session is created on first use. Pass the
# persistent session name as the first plain (non-dash) arg. Pass a host as the
# second plain arg to attach over SSH; only tmux + bash are needed there. Any
# dash-prefixed arg is forwarded to tmux as a global flag (e.g. -CC for iTerm2
# control mode), so it needs no host placeholder.
#
#   ptmux-connect.sh my-session                 # attach locally
#   ptmux-connect.sh my-session devbox          # attach on devbox over SSH
#   ptmux-connect.sh -CC my-session             # attach locally in iTerm2 control mode
#   ptmux-connect.sh -CC my-session devbox      # ... on devbox over SSH

set -euo pipefail

usage() {
  printf 'Usage: %s [TMUX_GLOBAL_FLAG ...] SESSION [HOST]\n' "${0##*/}" >&2
}

flags=()
positionals=()

for arg in "$@"; do
  case "$arg" in
    -*)
      flags+=("$arg")
      ;;
    *)
      positionals+=("$arg")
      ;;
  esac
done

if [ "${#positionals[@]}" -eq 0 ] || [ -z "${positionals[0]}" ]; then
  echo "ptmux-connect: a session name is required." >&2
  usage
  exit 2
fi

if [ "${#positionals[@]}" -gt 2 ]; then
  echo "ptmux-connect: too many non-flag arguments." >&2
  usage
  exit 2
fi

session=${positionals[0]}

if [ "${#positionals[@]}" -eq 1 ]; then
  host=${PTMUX_HOST:-}
else
  host=${positionals[1]}
fi

# Find the helper beside this script, independent of the caller's cwd.
script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
script=$(<"$script_dir/ptmux-attach.sh")

if [ -z "$host" ]; then
  exec bash -c "$script" _ "$session" "${flags[@]}"
else
  # Quote one argument for the login shell used by SSH. This uses only POSIX
  # single-quote syntax, while preserving every byte except NUL.
  shell_quote() {
    local value=$1

    value=${value//\'/\'\\\'\'}
    printf "'%s'" "$value"
  }

  printf -v remote_command 'bash -c %s _ %s' \
    "$(shell_quote "$script")" \
    "$(shell_quote "$session")"

  for flag in "${flags[@]}"; do
    remote_command+=" $(shell_quote "$flag")"
  done

  exec ssh -t "$host" "$remote_command"
fi
