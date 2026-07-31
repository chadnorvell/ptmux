#!/usr/bin/env bash
#
# Attach a throwaway, auto-destroyed tmux session grouped onto the persistent
# session, creating the persistent session as detached first if it does not yet
# exist. Grouping shares windows with the persistent session;
# `destroy-unattached on` is set only on the throwaway, so disconnecting tears
# down just your view — never the persistent session or anything running inside
# it. Without the `create-if-absent` step, grouping onto a missing session
# would make YOUR session the session of record, and `destroy-unattached` would
# kill it and everything under it on disconnect.
#
# Requires only tmux, run under bash. All args ($@) are passed straight to tmux
# as GLOBAL flags, before the subcommand (e.g. -CC to start in control mode for
# iTerm2 native windows).
#
# CONSTRAINT: this file is shipped VERBATIM inside a single-quoted `bash -c`
# over SSH, so it must contain NO single-quote characters anywhere — including
# in comments. Keep apostrophes out.

set -e

if [ -n "${TMUX:-}" ]; then
  echo "tmux: already inside a session; detach first or run from a plain shell." >&2
  exit 1
fi

if [ "$#" -eq 0 ] || [ -z "$1" ]; then
  echo "Usage: ptmux-attach.sh SESSION [TMUX_GLOBAL_FLAG ...]" >&2
  exit 2
fi

session=$1
shift

# Socket and configuration flags must also be used while creating the
# persistent session. Client-only flags such as -CC belong only on the final
# attaching command because they require a terminal.
server_flags=()
tmux_flags=("$@")

for ((i = 0; i < ${#tmux_flags[@]}; i++)); do
  flag=${tmux_flags[i]}

  case "$flag" in
    -L|-S|-f)
      server_flags+=("$flag")
      if ((i + 1 < ${#tmux_flags[@]})); then
        ((i += 1))
        server_flags+=("${tmux_flags[i]}")
      fi
      ;;
    -L?*|-S?*|-f?*)
      server_flags+=("$flag")
      ;;
  esac
done

if ! tmux "${server_flags[@]}" has-session -t "=$session" 2>/dev/null; then
  # A concurrent invocation may create it between these two commands.
  tmux "${server_flags[@]}" new-session -d -s "$session" 2>/dev/null ||
    tmux "${server_flags[@]}" has-session -t "=$session"
fi

new="$session-$$-$RANDOM"

# "$@" are tmux global flags (e.g. -CC), placed immediately after tmux so they
# land before the new-session subcommand; empty when none were passed.
exec tmux "$@" new-session -t "=$session" -s "$new" \; set-option -t "$new" destroy-unattached on
