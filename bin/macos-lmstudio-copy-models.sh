#!/usr/bin/env bash
set -euxo pipefail

# enable alias expansion
shopt -s expand_aliases

set +ux
source ~/.bash_aliases

set -ux

for cmd in rsynct rsyncc; do
  eval "$cmd ~/.lmstudio/hub/models/ lms@$1:.lmstudio/hub/models/"
done
for cmd in rsynct rsyncc; do
  eval "$cmd ~/.lmstudio/models/     lms@$1:.lmstudio/models/"
done
