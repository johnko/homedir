#!/usr/bin/env bash
set -euo pipefail

REMOTE_COMMAND="${1:-}"
if [[ -z "$REMOTE_COMMAND" ]]; then
  echo "ERROR: remote command not detected"
  exit 1
fi

if [[ -e /Users ]]; then
  cd ~/
  if [[ -e .ssh/config ]]; then
    USERS=$(ls -1 /Users | grep -v -E 'Shared|agent|john')
    HOSTS=$(grep -B2 '\.local' .ssh/config | grep '^Host ' | sed 's/^Host //')

    SELECTED_HOSTS=()
    for h in $HOSTS; do
      read -r -p "Include host '$h'? [Y/n] " reply
      if [[ ! "$reply" =~ ^[Nn]$ ]]; then
        SELECTED_HOSTS+=("$h")
      fi
    done

    set -x
    for u in $USERS; do
      for h in "${SELECTED_HOSTS[@]}"; do
        ssh "${u}@${h}" "$REMOTE_COMMAND" || true
      done
    done
  fi
else
  echo "ERROR: macOS not detected"
  exit 1
fi
