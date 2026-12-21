#!/usr/bin/env bash
set -euo pipefail

set +u
REMOTE_COMMAND="$1"
if [[ -z $REMOTE_COMMAND ]]; then
  echo "ERROR: remote command not detected"
  exit 1
fi
set -u

if [[ -e /Users ]]; then
  set -x
  cd ~/
  if [[ -e .ssh/config ]]; then
    USERS=$( ls -1 /Users | grep -v -E 'Shared|agent|john' )
    HOSTS=$( cat .ssh/config | grep -B2 '\.local' | grep '^Host ' | sed 's/^Host //' )
    for u in $USERS; do
      for h in $HOSTS; do
        ssh ${u}@${h} "$REMOTE_COMMAND" || true
      done
    done
  fi
else
  set +x
  echo "ERROR: macOS not detected"
  exit 1
fi
