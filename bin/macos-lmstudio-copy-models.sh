#!/usr/bin/env bash
set -euxo pipefail

# enable alias expansion
shopt -s expand_aliases

set +ux
source ~/.bash_aliases

set -ux
rsynct ~/.lmstudio/models/ lms@$1:.lmstudio/models/

rsyncc ~/.lmstudio/models/ lms@$1:.lmstudio/models/
